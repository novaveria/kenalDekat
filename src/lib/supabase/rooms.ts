"use client";

import { buildDeck } from "@/data/questions";
import type { CategoryId } from "@/types";
import type { PlayerRow, RoomRow } from "@/types/database";
import { ensureSession, getSupabase } from "./client";

/** Errors raised by the SQL functions, mapped to something a player can read. */
const ERROR_MESSAGES: Record<string, string> = {
  not_authenticated: "Sesi kamu habis. Coba muat ulang halaman.",
  room_not_found: "Kode room-nya nggak ketemu. Cek lagi, ya.",
  room_full: "Room-nya udah penuh (maksimal 35 orang).",
  room_already_started: "Room ini udah mulai main.",
  nickname_taken: "Nama itu udah dipakai di room ini.",
  not_host: "Cuma admin room yang bisa melakukan ini.",
  not_a_member: "Kamu nggak ada di room ini.",
  game_not_running: "Permainannya belum jalan.",
  empty_deck: "Nggak ada pertanyaan buat kategori yang dipilih.",
  cannot_kick_self: "Kamu nggak bisa ngeluarin diri sendiri.",
  could_not_generate_room_code: "Gagal bikin kode room. Coba lagi.",
};

export class RoomError extends Error {
  constructor(public readonly code: string) {
    super(ERROR_MESSAGES[code] ?? "Ada yang nggak beres. Coba lagi sebentar.");
    this.name = "RoomError";
  }
}

function toRoomError(error: { message: string }): RoomError {
  const known = Object.keys(ERROR_MESSAGES).find((code) =>
    error.message.includes(code),
  );
  return new RoomError(known ?? error.message);
}

export async function createRoom(
  nickname: string,
  categories: CategoryId[] = [],
  cardLimit: number | null = null,
): Promise<RoomRow> {
  await ensureSession();
  const { data, error } = await getSupabase().rpc("create_room", {
    p_nickname: nickname,
    p_categories: categories,
    p_card_limit: cardLimit,
  });
  if (error) throw toRoomError(error);
  return data as RoomRow;
}

export async function joinRoom(
  code: string,
  nickname: string,
): Promise<RoomRow> {
  await ensureSession();
  const { data, error } = await getSupabase().rpc("join_room", {
    p_code: code.trim().toUpperCase(),
    p_nickname: nickname,
  });
  if (error) throw toRoomError(error);
  return data as RoomRow;
}

export async function startGame(
  roomId: string,
  categories: CategoryId[],
  cardLimit: number | null,
): Promise<RoomRow> {
  const deck = buildDeck(categories, cardLimit);
  const { data, error } = await getSupabase().rpc("start_game", {
    p_room_id: roomId,
    p_deck: deck,
    p_categories: categories,
    p_card_limit: cardLimit,
  });
  if (error) throw toRoomError(error);
  return data as RoomRow;
}

export async function revealCard(roomId: string): Promise<RoomRow> {
  const { data, error } = await getSupabase().rpc("reveal_card", {
    p_room_id: roomId,
  });
  if (error) throw toRoomError(error);
  return data as RoomRow;
}

export async function advanceCard(roomId: string): Promise<RoomRow> {
  const { data, error } = await getSupabase().rpc("advance_card", {
    p_room_id: roomId,
  });
  if (error) throw toRoomError(error);
  return data as RoomRow;
}

export async function leaveRoom(roomId: string): Promise<void> {
  const { error } = await getSupabase().rpc("leave_room", {
    p_room_id: roomId,
  });
  if (error) throw toRoomError(error);
}

export async function kickPlayer(
  roomId: string,
  playerId: string,
): Promise<void> {
  const { error } = await getSupabase().rpc("kick_player", {
    p_room_id: roomId,
    p_player_id: playerId,
  });
  if (error) throw toRoomError(error);
}

export async function fetchRoom(roomId: string): Promise<RoomRow | null> {
  const { data, error } = await getSupabase()
    .from("rooms")
    .select("*")
    .eq("id", roomId)
    .maybeSingle();
  if (error) throw toRoomError(error);
  return data;
}

export async function fetchPlayers(roomId: string): Promise<PlayerRow[]> {
  const { data, error } = await getSupabase()
    .from("players")
    .select("*")
    .eq("room_id", roomId)
    .order("seat", { ascending: true });
  if (error) throw toRoomError(error);
  return data ?? [];
}

/**
 * Whose turn it is. Seats are stable, so the turn counter simply walks the
 * seat-ordered roster — players leaving mid-game never break the rotation.
 */
export function currentPlayer(
  players: PlayerRow[],
  turnIndex: number,
): PlayerRow | null {
  if (players.length === 0) return null;
  return players[turnIndex % players.length];
}
