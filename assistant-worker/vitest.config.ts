import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [
    {
      // wrangler.toml bundles *.md as text; mirror that so src/index.ts loads.
      name: "md-as-text",
      transform(code, id) {
        if (id.endsWith(".md")) return { code: `export default ${JSON.stringify(code)};`, map: null };
        return null;
      },
    },
  ],
  resolve: {
    alias: {
      // Only exists inside the Workers runtime.
      "cloudflare:workers": new URL("./test/stubs/cloudflare-workers.ts", import.meta.url).pathname,
    },
  },
  test: { include: ["test/**/*.test.ts"] },
});
