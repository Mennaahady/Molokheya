# Assistant Worker: what it can cost, and what protects it

Written 2026-10-23 for Menna. Prices are the Claude API list as of 2026-10-06.

## The most it can spend in a day

**About $12.76 per Cairo day, about $380 per 30 days, if every cap is hit every day.**
`src/spend.ts` calculates it and `test/spend.test.ts` fails if a change pushes it past $15,
so a raised limit or a dearer model cannot slip in unnoticed.

How it is made up:

| Route | Requests a day, at most | Model | Worst case each | Total |
|---|---|---|---|---|
| Plus | 400 (`LIMITS.plusGlobal`) | Haiku 5.5 (since 2026-11-10) | under $0.004 | under $1.6 |
| Everything else | 2,600 (3,000 minus the Plus 400) | Haiku 5.5 | about $0.0007 | about $1.8 |

The figures assume a full-size plan snapshot, a full chat history, the longest allowed
message and the full output cap on every single request, and count one token per two
characters, which over-counts English and Arabic. A real day will cost a small fraction.

## Why there is a separate Plus cap

The Plus route runs the dearer model. Whether a person is Plus is read from a Firestore
document the signed-in user can write themselves (there is no server-side receipt check
yet), so someone could mark themselves Plus without paying. Without the Plus pool they
could then use the whole 3,000-request global allowance at the Plus price, about $82 a day.
With it, the Plus route stops at 400 requests a day for everybody combined. When the pool
is used up, Plus members see the same "limit reached" message as at the global ceiling and
free users are unaffected.

## What protects it

1. **Real accounts only.** The Worker now refuses anonymous Firebase accounts and tokens
   with no sign-in provider. The app only signs in with Google, Apple or email, but
   Firebase's public web key lets any script create unlimited anonymous accounts, each with
   its own daily allowance.
2. **Per-account daily limit:** 8 free, 40 Plus.
3. **Global ceiling:** 3,000 requests a day, of which at most 400 on the Plus route.
4. **Reserve before spend.** A slot is taken atomically before Claude is called and given
   back if the call fails, so parallel requests cannot overshoot.
5. **Input and output caps** on message length, history, snapshot and reply length.

## What you should do yourself (the Worker cannot do these)

- **Set a spend limit in the Anthropic Console** for the key the Worker uses, a little above
  the figure you are comfortable with (for example $20 a month while you are small). This is
  the real backstop: it works even if the Worker has a bug.
- **Turn off Anonymous sign-in** in the Firebase console (Authentication, Sign-in method),
  if you have not enabled it on purpose. The Worker already refuses those tokens, but there
  is no reason to leave the door open.
- Keep the Anthropic key only as a Wrangler secret. Never paste it into chat or commit it.

## What is still a weak spot

- **Fake Plus.** The Plus pool bounds the cost of this, it does not stop it. The real fix is
  to check the App Store receipt on a server and write the entitlement from there, so the
  client can no longer write its own subscription document. That belongs with the first
  paid launch.
- **One person can use many real accounts** (many Google accounts). Each gets its small
  daily allowance and the global caps still bound the total.
- **Optional: Firebase App Check** would make it harder for scripts that are not your app to
  call the Worker at all. It adds setup on iOS and web, so it is not in this change.

## Changing a limit

Edit `src/config.ts`, run `npx vitest run`, and read the new worst-case figure in
`test/spend.test.ts`. If the test fails, decide whether the new number is acceptable, then
update the figure in the test and in this note together.
