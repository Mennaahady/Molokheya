import { DurableObject } from "cloudflare:workers";

/**
 * One instance per scope (a user, or "global"). SQLite-backed storage.
 * Every method is synchronous SQL with no await inside, so a Durable Object
 * runs each call to completion before the next one starts: `reserve` is
 * atomic.
 */
export class UsageCounter extends DurableObject {
  constructor(ctx: DurableObjectState, env: Cloudflare.Env) {
    super(ctx, env);
    ctx.storage.sql.exec(
      "CREATE TABLE IF NOT EXISTS usage (day TEXT PRIMARY KEY, count INTEGER NOT NULL)",
    );
  }

  private current(day: string): number {
    const rows = this.ctx.storage.sql.exec("SELECT count FROM usage WHERE day = ?", day).toArray();
    return rows.length === 0 ? 0 : Number(rows[0].count);
  }

  async count(day: string): Promise<number> {
    return this.current(day);
  }

  async reserve(day: string, limit: number): Promise<{ allowed: boolean; count: number }> {
    // Old days are dead weight; keep the table at one row.
    this.ctx.storage.sql.exec("DELETE FROM usage WHERE day <> ?", day);
    const current = this.current(day);
    if (current >= limit) return { allowed: false, count: current };
    this.ctx.storage.sql.exec(
      "INSERT INTO usage (day, count) VALUES (?, 1) " +
        "ON CONFLICT(day) DO UPDATE SET count = count + 1",
      day,
    );
    return { allowed: true, count: current + 1 };
  }

  async release(day: string): Promise<void> {
    this.ctx.storage.sql.exec("UPDATE usage SET count = MAX(count - 1, 0) WHERE day = ?", day);
  }
}
