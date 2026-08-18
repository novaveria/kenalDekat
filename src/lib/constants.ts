/** Hard ceiling for a single room. */
export const MAX_PLAYERS = 35;

/** Room codes are uppercase alphanumeric, ambiguous glyphs (0/O, 1/I) removed. */
export const ROOM_CODE_LENGTH = 6;
export const ROOM_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

/** Card-limit presets the admin picks from before starting. `null` = unlimited. */
export const CARD_LIMIT_OPTIONS = [20, 50, 100, null] as const;

export const NICKNAME_MAX_LENGTH = 16;
