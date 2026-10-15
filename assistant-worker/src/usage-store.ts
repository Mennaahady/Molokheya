import type { UsageCounter } from "./usage-counter";

export interface Reservation {
  allowed: boolean;
  /** The count after this call: incremented when allowed, unchanged when not. */
  count: number;
}

export interface UsageStore {
  count(scope: string, day: string): Promise<number>;
  /**
   * Atomically takes one slot if the scope is under `limit`. The check and the
   * increment are one step, so parallel requests cannot all see room.
   */
  reserve(scope: string, day: string, limit: number): Promise<Reservation>;
  /** Gives a reserved slot back (a Claude call that failed). Never below zero. */
  release(scope: string, day: string): Promise<void>;
}

export class InMemoryUsageStore implements UsageStore {
  private readonly counts = new Map<string, number>();

  async count(scope: string, day: string): Promise<number> {
    return this.counts.get(`${scope}|${day}`) ?? 0;
  }

  async reserve(scope: string, day: string, limit: number): Promise<Reservation> {
    const key = `${scope}|${day}`;
    const current = this.counts.get(key) ?? 0;
    if (current >= limit) return { allowed: false, count: current };
    this.counts.set(key, current + 1);
    return { allowed: true, count: current + 1 };
  }

  async release(scope: string, day: string): Promise<void> {
    const key = `${scope}|${day}`;
    this.counts.set(key, Math.max(0, (this.counts.get(key) ?? 0) - 1));
  }
}

export class DurableObjectUsageStore implements UsageStore {
  constructor(private readonly namespace: DurableObjectNamespace<UsageCounter>) {}

  private stub(scope: string) {
    return this.namespace.get(this.namespace.idFromName(scope));
  }

  count(scope: string, day: string): Promise<number> {
    return this.stub(scope).count(day);
  }

  reserve(scope: string, day: string, limit: number): Promise<Reservation> {
    return this.stub(scope).reserve(day, limit);
  }

  release(scope: string, day: string): Promise<void> {
    return this.stub(scope).release(day);
  }
}
