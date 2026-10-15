export const LIMITS = { free: 8, plus: 40, global: 3000 } as const;

export const MODELS = {
  free: "claude-haiku-5-5",
  plus: "claude-sonnet-5-5",
} as const;

export const INPUT = { maxMessageChars: 500, maxHistoryTurns: 8, maxSnapshotChars: 6000 } as const;

export const MAX_OUTPUT_TOKENS = { free: 500, plus: 1200 } as const;

export const CAIRO_TZ = "Africa/Cairo";

/** The exact word the free-route model answers with for a Plus-only question. */
export const PLUS_REQUIRED_SENTINEL = "PLUS_REQUIRED";
