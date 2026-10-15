import { LIMITS } from "./config";

export type Tier = "free" | "plus";

export function limitFor(tier: Tier): number {
  return LIMITS[tier];
}
