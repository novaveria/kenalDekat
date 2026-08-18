export type CategoryId =
  | "pengalaman"
  | "profil"
  | "cita-cita"
  | "deep-talk"
  | "ice-breaker";

export interface Category {
  id: CategoryId;
  /** Indonesian label shown in the UI. */
  label: string;
  description: string;
  emoji: string;
  /** Tailwind token name, e.g. `cat-deep`. */
  color: string;
}

export interface Question {
  id: string;
  category: CategoryId;
  text: string;
}
