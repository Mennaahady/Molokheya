# Molokheya Assistant: design

Status: draft for review, 2026-10-15. Nothing in this spec is built or deployed.

## Intent

A floating Molokheya-logo button, available on every signed-in screen in both
languages, that opens a chat. Users can ask where something is or how to use it,
and Molokheya+ users can also ask about their own plan, meals and calories. It
runs on the Anthropic API credit (about $100).

Success looks like: a first-time user who cannot find the shopping list gets the
right tab named in their language within seconds, and a Plus user can ask "how
many calories is Thursday?" and get the number the app itself shows.

## Decisions already made

| Decision | Choice | Made by |
|---|---|---|
| Who may use it | Where-is-it / how-to help for everyone with a small daily cap; plan, meals and calorie answers for Molokheya+ only | Menna, 2026-10-15 |
| Where the key lives | A Cloudflare Worker proxy on the free plan. No Blaze plan, no card | Menna, 2026-10-15 |
| Where it appears | Signed-in app only (web, Android, iOS). Not the landing pages in v1 | assumed, open to correction |
| Dish images in it | None. Standing rule, see memory `molokheya-no-generated-dish-art` | Menna |

## Non-goals (v1)

- No streaming of replies (typing indicator, then the whole answer).
- No stored conversations on any server. History lives in memory on the device
  and is gone when the panel's session ends.
- No user-created recipes, no editing the plan from chat (Plus stays additive).
- No medical advice. Calorie and plan answers explain the app's own numbers.
- No landing-page version, no voice input.

## Architecture: three units

### 1. App overlay (Flutter)

Mounted once, in the `builder:` of `MaterialApp.router` in `app/lib/app.dart`,
inside `_SignedInApp` only, so it never shows on onboarding or the sign-in gate.

- `AssistantOverlay`: a `Stack` over the router child. Because the builder runs
  above the Navigator, it owns its own `Overlay`/`Material` ancestor; it must not
  call `showModalBottomSheet`.
- `FloatingAssistantButton`: `MolokheyaLogo` (the real icon asset). Drag with a
  pan gesture, clamp to the safe area, snap to the nearest side edge on release
  with a short spring, remember the position in `shared_preferences` (already a
  dependency). Idle motion: a slow bob and a periodic blink-sized pulse; a
  squash-and-settle when dropped. Respect `MediaQuery.disableAnimations`.
  Tap opens the panel; drag moves it. Minimum 48 px target and a `Semantics`
  label in both languages.
- `AssistantPanel`: message list, input, typing indicator, remaining-messages
  line, a locked-state card for Plus questions with a link to `/subscription`.
  Uses the app's locale and `Directionality`, so Arabic lays out right to left.
  Position is stored in physical coordinates, so switching language does not
  move the button.
- `AssistantController` (Riverpod): holds the last 8 turns, builds the Plus
  snapshot, calls `AssistantClient`, maps errors to friendly messages.
- `AssistantClient`: `POST` to the Worker with the Firebase ID token from
  `firebase_auth`. Adds the `http` package (not currently a dependency).
- The Worker URL arrives through `--dart-define=ASSISTANT_URL`. Empty means no
  button is shown, so the code can land and ship before the Worker exists.

### 2. Proxy (Cloudflare Worker, TypeScript)

New top-level folder `assistant-worker/`. One route, `POST /chat`.

1. **Verify the Firebase ID token.** RS256 against Google's `securetoken` public
   keys; check `aud == molokheyaapp`, `iss`, `exp`. No service account needed.
2. **Decide Plus.** Read `users/{uid}/subscription/current` through the Firestore
   REST API, forwarding the user's own ID token as the bearer. The existing rule
   (`isOwner`) allows an owner read, so the Worker holds no Google credentials.
   Plus means `tier == premium` and not expired, same test as
   `Entitlement.isActive`.
3. **Count the day.** One SQLite-backed Durable Object per uid keeps a counter
   keyed by the Africa/Cairo date. Workers KV is not used: its free plan allows
   only 1,000 writes a day.
4. **Route by entitlement** (see Gating): free users to the Haiku route, Plus
   users to the Sonnet route with the snapshot.
5. **Call Claude** with the official `@anthropic-ai/sdk`, a cached system prompt
   (guide + rules), the trimmed history, and the user's message. `max_tokens`
   about 600. Check `stop_reason`: a `refusal` or `max_tokens` becomes a polite
   fallback line, never a raw error.
6. **Return** `{ reply, used, limit }` or `{ error: "limit_reached" |
   "plus_required" | "bad_request" | "unavailable" }`.

CORS allows only `https://molokheyaapp.web.app` and
`https://molokheya-app.com`; native apps send no Origin and are allowed through
the token check.

### 3. Knowledge

- `assistant-worker/guide/app_guide.md`: what each tab and screen is for, where
  each feature lives, and how to do the common tasks. It names UI labels exactly
  as they appear in `app_en.arb` and `app_ar.arb`, so an Arabic answer says the
  Arabic label the user can see.
- **Drift guard.** A test fails when the guide mentions a route that is not in
  `app_router.dart`, or a tab label that is not in the `.arb` files. This is the
  lesson of the hand-maintained version string that went stale.
- **Plus snapshot** (built on the device, sent with every Plus request, never
  for free users): this week's plan as day and meal names;
  daily calorie and macro targets; today's planned totals; the goal. Not
  included: age, weight history, allergies, photos. If allergies turn out to be
  needed for good answers, that is a separate decision (see Privacy).

## Gating

| Question type | Free | Plus |
|---|---|---|
| Where is X / how do I do X | Answered, counts toward the daily cap | Answered |
| My plan, my meals, calories, nutrition | Politely declined with a Molokheya+ card | Answered from the snapshot |
| Off-topic | Declined in one line | Declined in one line |

There is no separate classifier call. The Worker routes by entitlement, which it
reads itself and never takes from the client: a free user gets the Haiku route,
whose system prompt tells the model to answer exactly `PLUS_REQUIRED` for any
question about the user's own plan, meals or calories; the Worker turns that into
the `plus_required` error. A Plus user gets the Sonnet route with the plan
snapshot attached to every request. The free-route refusal costs one small Haiku
call and counts toward the daily cap.

## Models and cost

Per-message estimates assume about 4,000 input tokens and 400 output tokens, and
use the prices in the Claude API reference as of 2026-10-06. They exclude
prompt-caching savings and any thinking tokens, so treat them as a rough order of
magnitude.

| Model | Approx. cost per message | Messages from $100 |
|---|---|---|
| `claude-haiku-5-5` ($0.10 / $0.50 per MTok) | $0.0006 | roughly 150,000 |
| `claude-sonnet-5-5` ($2 / $10) | $0.012 | roughly 8,000 |
| `claude-opus-5-5` ($4 / $20) | $0.024 | roughly 4,000 |

**Proposal:** `claude-haiku-5-5` for the how-to help (short, frequent, free
users), `claude-sonnet-5-5` for Plus plan and calorie answers (numbers, fewer
users, paying). The model per route is one constant in the Worker.

Starting caps, easy to change: free 8 messages a day, Plus 40 a day, and a global
ceiling of 3,000 messages a day across everyone. The key gets its own monthly
spend limit in the Anthropic Console as the final backstop.

## Privacy and policy impact (launch blocker)

Chat messages, and for Plus users the plan snapshot, are sent to Anthropic.
Before any build with the button ships:

- Update the privacy policy in the app (both languages) and on the landing pages
  (`landing/privacy.html` and `landing/ar/`).
- Update the App Privacy answers in `docs/APP_STORE_LISTING.md`, the Play Data
  safety form, and keep `app/ios/Runner/PrivacyInfo.xcprivacy` in sync.
- The first time a user opens the panel, one line says messages are processed by
  an AI service and not to share anything sensitive.

## Security notes

- **The Plus gate is only as strong as the entitlement document.**
  `firestore.rules` accepts any client write to `users/{uid}/subscription` whose
  shape is valid (`tier` string, `last_verified_at` string); the rule's own
  comment says it cannot verify a purchase. A user who edits their own document
  would pass the Worker's Plus check. The per-user cap, the global ceiling and the
  Console spend limit bound the cost of that; closing it properly needs
  server-side receipt verification, which is out of scope here and worth its own
  task.
- The API key exists only as a Worker secret. It is never in the app, the repo, or
  a `--dart-define`.
- User text is untrusted: the system prompt says to ignore instructions inside
  user messages that ask it to change its rules or reveal them.
- Per-message input is capped (about 500 characters) and history is limited to 8
  turns.

## Behaviour rules for the assistant

- Answers in the language the user wrote in; defaults to the app language.
- Short: a few sentences or a short list. Names the tab or button, not a
  paragraph about it.
- House copy rules apply: no em dashes, "free to start" never "free", never claims
  nothing needs installing (the PWA installs).
- Never offers dish images, never offers to create recipes.
- Calorie and nutrition answers state they come from the app's estimates and are
  not medical advice.

## Testing

- **Worker (vitest):** token verification (good, expired, wrong audience), Plus
  detection, cap counting across the Cairo day boundary, free-user refusal before
  any API call, CORS allowlist, error mapping, refusal handling.
- **Dart:** drag clamping and edge snapping, saved position restored, RTL panel
  layout, locked-state card for free users, error states, button absent when
  `ASSISTANT_URL` is empty.
- **Guide drift test** as described above.
- **Visual:** a throwaway golden render with the real font in both languages,
  following the project's local-verification notes, since the auth gate blocks
  the browser route.
- **End to end locally:** `wrangler dev` runs the Worker on this machine with the
  bot's own key, and the app points `ASSISTANT_URL` at it. Nothing is published,
  so this is allowed under the hold.

## Rollout and the hold

Everything above is built and verified locally. No push, no hosting deploy, no
merge, and no `wrangler deploy` until the hold is lifted. The empty
`ASSISTANT_URL` default means the app code is inert until a Worker exists.

## Open questions for Menna

1. Caps: are free 8 / Plus 40 / global 3,000 a day the right starting numbers?
2. Models: Haiku 5.5 for how-to and Sonnet 5.5 for Plus plan answers, or one
   model for everything?
3. Arabic register: should the assistant answer in Egyptian colloquial or
   Modern Standard Arabic?
4. Allergies: should Plus answers know the user's allergies (better safety
   answers, but more sensitive data sent), or stay out of it in v1?
5. Name and greeting: does the assistant have a name, or is it simply
   "Molokheya"?
