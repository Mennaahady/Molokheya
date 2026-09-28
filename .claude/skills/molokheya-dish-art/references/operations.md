# Running the generator: costs, mechanics and recovery

Read this before a run that spends. Everything here was learned by hitting it.

## Cost

`bytedance/seedream-5.0-lite` is **6 credits an image**. The other two image
models the CLI lists — `google/gemini-3.1-flash-image` (10cr) and
`google/gemini-3-pro-image` (20cr) — show as `locked (upgrade)` on Menna's
plan, so seedream is the only option unless that changes. Check with:

```bash
npx --yes @superdesign/cli@latest list-models --type image
```

All 95 dishes is **570 credits**. Balance started at 100. Quote before
assuming: prices and plans change, and `generate.py` stops the run if a quote
comes back at anything other than 6.

**Spending credits is spending money.** Relay the model, the image count and
the total, and get explicit confirmation in the conversation before a run
that spends. A quote is free and creates no charge; `confirm-generation` is
the moment money moves.

## The project

Project id `dbff54ef-88e7-4986-b95b-d123e642237f`, team "Personal", created
2026-09-27. Canvas:
`https://superdesign.dev/teams/60c2db97-679a-4ca6-b156-4e7158830902/projects/dbff54ef-88e7-4986-b95b-d123e642237f`

Reuse it rather than creating a new one, so every dish lands in one ledger.

## Auth

The bare command IS the preflight — it prints an `auth:` line. Read it rather
than probing with a real command:

```bash
npx --yes @superdesign/cli@latest
```

If it says not authenticated, **stop and ask Menna to run
`npx --yes @superdesign/cli@latest login` herself.** It is a browser OAuth
flow and signing into her accounts is not something to do on her behalf.

## The three mechanics that will bite

**1. A confirm that times out is not a failure.** The CLI's HTTP client gives
up at 30 seconds while the image is still rendering. The charge has already
landed and the generation is still running. Confirmation is **idempotent** —
re-run the same command or collect from `list-generations` afterwards. Never
request a replacement quote after confirming; that pays twice.

**2. `list-generations` returns newest first.** Two images downloaded in
listing order will be swapped relative to the order they were requested.
Match on the generation id, which is the same id the quote returned — never
on position. `generate.py` keeps a `{generation_id: dish_id}` map for exactly
this reason; the first manual run got koshari and molokheya the wrong way
round.

**3. `npx` needs its `.cmd` extension on Windows.** `subprocess` with a bare
`"npx"` raises `FileNotFoundError: [WinError 2]`. Use
`shutil.which("npx.cmd") or shutil.which("npx")`.

## Collecting results

```bash
npx --yes @superdesign/cli@latest list-generations --project-id <id> --full
```

Returns each generation's id, prompt, credits and a public `.jpg` URL. Fetch
with `curl -sS -o <dish>.jpg "<url>"`. Output goes to
`social/out/dishes/anime/`, which is gitignored — **the prompts are the
reproducible artefact, not the pixels.** Keep the briefs in version control
and let the images be regenerable.

## Other engines, and why they are not used

| Engine | State |
|---|---|
| Hugging Face / FLUX | **dead.** Every provider returns 402 Payment Required — nscale, fal-ai, together — and the free `hf-inference` route returns 410 Gone. The account's included inference credit is spent. `tools/dish_images/` still works if credit is ever added; it resumes over the 58 photos already on disk. |
| Runway, Higgsfield | paid, declined |
| Gemini direct | refuses image generation on the free tier outright: `free_tier_requests, limit: 0`. Needs billing enabled. |
| Adobe, Canva | installed but need OAuth authorization before their tools work |
| DeepSeek | no image endpoint at all — text and vision-understanding only. A key labelled "Flash" is almost certainly Google's, not DeepSeek's. |

A note on that last row: a token starting `hf_` is Hugging Face; one starting
`AQ.` is Google. Check the prefix before sending a credential anywhere, and
never send one service's key to another service's endpoint.

## Credit-free fallback

`tools/dish_art/generate.py` draws all 95 as flat SVG at zero cost. Menna
rejected that style for the app, but it remains complete, deterministic and
instantly regenerable, so it is the honest fallback for any surface that
needs full coverage before the anime set is finished — and it is what ships
if the budget never arrives.
