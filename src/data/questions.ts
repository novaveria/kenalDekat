import raw from "./questions.json";
import type { CategoryId, Question } from "@/types";

export const QUESTIONS = raw as Question[];

/** Lookup used by the game screen: the deck stores ids, not question text. */
export const QUESTIONS_BY_ID = new Map(QUESTIONS.map((q) => [q.id, q]));

export function getQuestion(id: string): Question | undefined {
  return QUESTIONS_BY_ID.get(id);
}

export function questionsInCategories(categories: CategoryId[]): Question[] {
  if (categories.length === 0) return QUESTIONS;
  const wanted = new Set(categories);
  return QUESTIONS.filter((q) => wanted.has(q.category));
}

export function countByCategory(): Record<CategoryId, number> {
  return QUESTIONS.reduce(
    (acc, q) => {
      acc[q.category] = (acc[q.category] ?? 0) + 1;
      return acc;
    },
    {} as Record<CategoryId, number>,
  );
}

/** Fisher–Yates. Returns a new array; never mutates the source deck. */
export function shuffle<T>(items: readonly T[]): T[] {
  const out = [...items];
  for (let i = out.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [out[i], out[j]] = [out[j], out[i]];
  }
  return out;
}

/**
 * Build the shuffled deck the host writes to the room row. Every client owns
 * the same questions.json, so syncing ids is enough to sync the game.
 */
export function buildDeck(
  categories: CategoryId[],
  cardLimit: number | null,
): string[] {
  const ids = shuffle(questionsInCategories(categories)).map((q) => q.id);
  return cardLimit === null ? ids : ids.slice(0, cardLimit);
}
