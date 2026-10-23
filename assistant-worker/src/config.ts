/**
 * Daily caps, counted per Cairo day. `global` is every request from everyone.
 * `plusGlobal` is a second, smaller cap on the Plus route alone, because that
 * route runs the expensive model: without it, anyone who can mark themselves
 * Plus (the subscription document is client-writable) could spend the whole
 * global allowance at the Plus price. src/spend.ts turns these into a dollar
 * ceiling and a test pins it.
 */
export const LIMITS = { free: 8, plus: 40, global: 3000, plusGlobal: 400 } as const;

export const MODELS = {
  free: "claude-haiku-5-5",
  plus: "claude-sonnet-5-5",
} as const;

export const INPUT = { maxMessageChars: 500, maxHistoryTurns: 8, maxSnapshotChars: 6000 } as const;

export const MAX_OUTPUT_TOKENS = { free: 500, plus: 1200 } as const;

export const CAIRO_TZ = "Africa/Cairo";

/** The exact word the free-route model answers with for a Plus-only question. */
export const PLUS_REQUIRED_SENTINEL = "PLUS_REQUIRED";
