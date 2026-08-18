"use client";

import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import type { Database } from "@/types/database";

export type Client = SupabaseClient<Database>;

let client: Client | null = null;

/**
 * Browser Supabase client. Created lazily so a missing key surfaces as a clear
 * runtime error in the UI instead of breaking the production build.
 */
export function getSupabase(): Client {
  if (client) return client;

  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

  if (!url || !anonKey) {
    throw new Error(
      "Supabase belum dikonfigurasi. Isi NEXT_PUBLIC_SUPABASE_URL dan NEXT_PUBLIC_SUPABASE_ANON_KEY di .env.local.",
    );
  }

  client = createClient<Database>(url, anonKey, {
    auth: { persistSession: true, autoRefreshToken: true },
    realtime: { params: { eventsPerSecond: 10 } },
  });

  return client;
}

export function isSupabaseConfigured(): boolean {
  return Boolean(
    process.env.NEXT_PUBLIC_SUPABASE_URL &&
      process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
  );
}

/**
 * Every player is an anonymous Supabase user — that is what makes `auth.uid()`
 * usable in the RLS policies. Safe to call repeatedly.
 */
export async function ensureSession(): Promise<string> {
  const supabase = getSupabase();

  const { data } = await supabase.auth.getSession();
  if (data.session?.user) return data.session.user.id;

  const { data: signedIn, error } = await supabase.auth.signInAnonymously();
  if (error || !signedIn.user) {
    throw new Error(
      error?.message ??
        "Gagal memulai sesi. Pastikan Anonymous sign-in aktif di Supabase.",
    );
  }

  return signedIn.user.id;
}
