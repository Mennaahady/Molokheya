import { INPUT, LIMITS, MAX_OUTPUT_TOKENS } from "./config";

/**
 * US dollars per million tokens, from the Claude API price list as of
 * 2026-10-06. Update these when Anthropic changes its prices; the test in
 * test/spend.test.ts then shows the new ceiling.
 */
export const PRICE_PER_MTOK = {
  free: { input: 0.1, output: 0.5 }, // claude-haiku-5-5
  plus: { input: 0.1, output: 0.5 }, // claude-haiku-5-5
} as const;

/**
 * Deliberately pessimistic: one token per two characters. English runs nearer
 * four characters per token and Arabic nearer two to three, so this over-counts
 * on purpose and the ceiling below stays a ceiling.
 */
const CHARS_PER_TOKEN = 2;

/** The `<plan_snapshot>` wrapper and the blank line around the user's message. */
const SNAPSHOT_WRAPPER_CHARS = 60;

/**
 * Most tokens one request can send: the system prompt, the latest message, up
 * to the allowed history, and (Plus only) a full-size plan snapshot.
 */
export function worstCaseInputTokens(tier: "free" | "plus", systemChars: number): number {
  const chars =
    systemChars +
    INPUT.maxMessageChars +
    INPUT.maxHistoryTurns * INPUT.maxMessageChars +
    (tier === "plus" ? INPUT.maxSnapshotChars + SNAPSHOT_WRAPPER_CHARS : 0);
  return Math.ceil(chars / CHARS_PER_TOKEN);
}

/** The dearest a single request can be: maximum input, then the full output cap. */
export function worstCaseRequestUsd(tier: "free" | "plus", systemChars: number): number {
  const price = PRICE_PER_MTOK[tier];
  return (
    (worstCaseInputTokens(tier, systemChars) * price.input +
      MAX_OUTPUT_TOKENS[tier] * price.output) /
    1_000_000
  );
}

/**
 * The most the Worker can spend on Claude in one Cairo day, whoever is calling
 * and however many accounts they make: every Plus slot at the Plus price, every
 * other slot at the free price. The model's thinking tokens are inside the
 * output cap (they count against max_tokens), and prompt caching only lowers
 * the real figure.
 */
export function worstCaseDailyUsd(systemChars: { free: number; plus: number }): number {
  // Every request now runs the full route (a free account's first prompts included),
  // so every slot is priced at the Plus price. `systemChars.free` is kept so the
  // callers and the test do not change shape.
  void systemChars.free;
  return LIMITS.global * worstCaseRequestUsd("plus", systemChars.plus);
}
