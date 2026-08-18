import type { Category } from "@/types";

export const CATEGORIES: Category[] = [
  {
    id: "pengalaman",
    label: "Pengalaman",
    description: "Cerita yang pernah kamu lewatin.",
    emoji: "🎒",
    color: "cat-pengalaman",
  },
  {
    id: "profil",
    label: "Profil & Hal Unik",
    description: "Kebiasaan dan sisi anehmu.",
    emoji: "🔍",
    color: "cat-profil",
  },
  {
    id: "cita-cita",
    label: "Cita-cita & Harapan",
    description: "Mimpi yang belum kesampaian.",
    emoji: "🌱",
    color: "cat-cita",
  },
  {
    id: "deep-talk",
    label: "Deep Talk",
    description: "Obrolan yang nusuk pelan-pelan.",
    emoji: "🌙",
    color: "cat-deep",
  },
  {
    id: "ice-breaker",
    label: "Ice Breaker",
    description: "Ringan, random, bikin ketawa.",
    emoji: "🎲",
    color: "cat-ice",
  },
];
