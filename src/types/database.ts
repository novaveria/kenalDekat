import type { CategoryId } from "./index";

export type RoomStatus = "lobby" | "playing" | "finished";

export type RoomRow = {
  id: string;
  code: string;
  host_id: string;
  status: RoomStatus;
  /** Empty array means "every category". */
  categories: CategoryId[];
  /** `null` means unlimited. */
  card_limit: number | null;
  /** Question ids from src/data/questions.json, in play order. */
  deck: string[];
  card_index: number;
  turn_index: number;
  is_revealed: boolean;
  created_at: string;
  updated_at: string;
  last_activity_at: string;
}

export type PlayerRow = {
  id: string;
  room_id: string;
  nickname: string;
  seat: number;
  is_host: boolean;
  joined_at: string;
  last_seen_at: string;
}

/** Shape consumed by `createClient<Database>()`. */
export type Database = {
  public: {
    Tables: {
      rooms: {
        Row: RoomRow;
        Insert: Partial<RoomRow> & Pick<RoomRow, "code" | "host_id">;
        Update: Partial<RoomRow>;
        Relationships: [];
      };
      players: {
        Row: PlayerRow;
        Insert: Omit<PlayerRow, "joined_at" | "last_seen_at" | "is_host"> &
          Partial<Pick<PlayerRow, "is_host">>;
        Update: Partial<PlayerRow>;
        Relationships: [
          {
            foreignKeyName: "players_room_id_fkey";
            columns: ["room_id"];
            isOneToOne: false;
            referencedRelation: "rooms";
            referencedColumns: ["id"];
          },
        ];
      };
    };
    Views: Record<never, never>;
    Functions: {
      create_room: {
        Args: {
          p_nickname: string;
          p_categories?: CategoryId[];
          p_card_limit?: number | null;
        };
        Returns: RoomRow;
      };
      join_room: {
        Args: { p_code: string; p_nickname: string };
        Returns: RoomRow;
      };
      start_game: {
        Args: {
          p_room_id: string;
          p_deck: string[];
          p_categories: CategoryId[];
          p_card_limit?: number | null;
        };
        Returns: RoomRow;
      };
      reveal_card: { Args: { p_room_id: string }; Returns: RoomRow };
      advance_card: { Args: { p_room_id: string }; Returns: RoomRow };
      leave_room: { Args: { p_room_id: string }; Returns: undefined };
      kick_player: {
        Args: { p_room_id: string; p_player_id: string };
        Returns: undefined;
      };
    };
    Enums: { room_status: RoomStatus };
    CompositeTypes: Record<never, never>;
  };
}
