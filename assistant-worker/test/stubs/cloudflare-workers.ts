// Stand-in for the "cloudflare:workers" module, which exists only inside the
// Workers runtime. Just enough for src/index.ts to be imported in tests.
export class DurableObject {
  constructor(
    readonly ctx: unknown,
    readonly env: unknown,
  ) {}
}
