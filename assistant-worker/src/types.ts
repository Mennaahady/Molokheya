export type Locale = "ar" | "en";
export type Role = "user" | "assistant";

export interface Turn {
  role: Role;
  content: string;
}

/** Built on the device for Molokheya+ users. Names and numbers only. */
export interface Snapshot {
  today: string;
  goal?: string | null;
  targets?: { calories: number; proteinG: number; carbsG: number; fatG: number; fiberG: number } | null;
  days: Record<string, Array<{ meal: string; servings: number; calories: number | null }>>;
  dayTotals: Record<
    string,
    { calories: number; proteinG: number; carbsG: number; fatG: number; incomplete: boolean }
  >;
}

export interface ChatRequest {
  message: string;
  history: Turn[];
  locale: Locale;
  snapshot?: Snapshot;
}

export type ErrorCode =
  | "limit_reached"
  | "plus_required"
  | "bad_request"
  | "unauthorized"
  | "unavailable";
