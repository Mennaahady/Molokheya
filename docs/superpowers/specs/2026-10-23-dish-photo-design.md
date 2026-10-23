# Dish photo: point the camera at a plate, get the dish and its calories

Proposed 2026-10-23 from Menna's question: "can we develop an AI camera thing that
looks at their Egyptian meals and counts calories or not?" **Proposed, not approved.
The open decisions at the end are waiting for her.** Ships no earlier than 1.2: 1.0 is
still waiting for review, and International Kitchens is the 1.1 release.

## Build status, 2026-10-23

The half that costs nothing to build or run is built, on the `dish-photo` branch. The half
that needs a paid service is not, because there is no subscription to pay for it yet.

**Built and tested** (497 tests pass, `flutter analyze` is clean):

- **Log what I ate** for Molokheya+, from the nutrition hub: find any dish across every
  kitchen, choose half, one, one and a half or two servings, and see the calories we
  computed for that portion. It works today, with no camera and no server.
- **Eaten today** card on the nutrition hub: the day's logged calories against the target.
  It counts only entries that carry `servings`, so old "I cooked this" entries are never
  reinterpreted as eating. No Firestore rule change was needed.
- **The photo flow**, against a fake recognizer in the tests: take a photo, get up to three
  dishes from our own catalogue (anything outside it is dropped), choose one, choose a
  portion. The recognizer is an interface (`DishRecognition`).

**Not built, and why:**

- **The recognizer itself** needs a Cloud Function holding a model key, which needs the
  Firebase pay-as-you-go plan and a funded API account. Neither exists yet.
- **The consent screen** and the privacy changes (App Privacy answers,
  `PrivacyInfo.xcprivacy`, privacy policy, review notes), which must move together with the
  recognizer and not before it.
- **The accuracy test**, which needs real photos and a few dollars of API credit at most
  (by my rough estimate the whole 450-photo set is under a dollar on the smallest model;
  the test is what measures it).

**Why this is safe to ship dark:** `kDishPhotoEnabled` is `false` and the default recognizer
always reports itself unavailable, so no shipped build can show the camera button or send a
photo anywhere. Nothing about App Privacy changes while it stays off. Turning it on is a
deliberate commit, as the comment on the switch says, and not a flag flip.

## Goal

Let a Molokheya+ member photograph what they are eating and have the app say which dish
it is and what that portion comes to, without typing.

## The finding that shapes everything

A camera cannot count the calories on an Egyptian plate. It cannot see the oil in
koshari, the ghee in the rice, what is inside the mahshi or how large the portion is, and
the same dish varies house to house. Estimating calories straight from pixels is the
unreliable part of every photo-calorie app.

What a camera *can* do well is **recognize the dish**. We already hold a computed,
sourced, reviewed calorie figure for every dish in the catalogue. So the feature is
recognition against our own catalogue, and the number shown is always ours:

1. Photograph the plate.
2. A vision model chooses the closest dishes **from our catalogue only**.
3. The person confirms the dish and chooses a portion.
4. The app shows and logs the calories we computed for that dish at that portion.

The honest label on the result is "calories for the Molokheya recipe at this portion",
never "calories in your plate".

## Decisions proposed

| Question | Proposal |
|---|---|
| What the AI does | Picks up to three dishes from the catalogue. It never invents a dish and never returns a calorie number |
| Where the numbers come from | The existing cost and nutrition calculators, as today. Nothing is estimated from the image |
| Free or Plus | Plus. Calories already follow Plus rules, and Plus is what pays for the cost of each call |
| Portion | The person chooses: half, one, one and a half, or two servings. No portion guessing from the photo in this version. (An earlier draft offered "my usual" from the saved portion, but that setting is the household size the person cooks for, not what one person eats, so it was dropped) |
| Is the photo kept | **No by default.** It is processed and discarded. Keeping it is the separate cooked-photo feature and does not depend on this one |
| Where the model runs | In the cloud, behind our own function. The model key is never in the app. On-device is considered below |
| Model | A current small, fast Claude vision model first, moved up only if the test below says it must. Cost per photo is measured in that test, not assumed here |
| Language | The result names the dish in the app's language. The model is only asked for catalogue ids |

## What this needs that does not exist yet

- **A backend.** `firebase.json` has no functions today. A callable Cloud Function holds
  the model key and is the only thing that talks to the model. Cloud Functions needs the
  project on the pay-as-you-go plan, which has not been confirmed for `molokheyaapp`.
- **A place to record what was eaten.** A cooked entry had no portion, and nothing in the
  app added up what a person ate: the nutrition screens are built from the planned week.
  So this feature needs a `servings` field on the entry and a "so far today" tally.
  **Built on 2026-10-23**, see Build status. Open decision 2 is answered as proposed
  and can still be reversed.
- **Disclosure.** Sending a photo to a third-party AI changes the App Privacy answers,
  `PrivacyInfo.xcprivacy`, the privacy policy and the in-app consent screen. See below.

## Parts

### In the app

- A **camera button** where the person logs a meal, on the add-meal sheet and the nutrition
  hub, shown only to Plus members with the feature switched on.
- **First use** shows one consent screen in plain words: the photo is sent to an AI service
  to recognize the dish, is not kept, and is not used to train anything. Declining leaves
  the manual way untouched.
- The photo goes through the existing `cooked_photo_processor` first, which re-encodes it
  to pixels so no location data can travel, and shrinks it to a size the model needs.
- **Result screen:** the top match large, two more below, "none of these, search instead"
  as a fixed last row. Each shows the dish name and the calories for the chosen portion.
- Low confidence is shown as a plain list of three, never as a confident single answer.

### In Cloud Functions

One callable, `recognizeDish`:

1. Requires a signed-in account. Rejects anything else.
2. Enforces a per-account daily limit and a project-wide daily ceiling, whatever the tier.
3. Sends the model **only** the downscaled image and the public catalogue (ids and names).
   No profile, health data, allergies or diet are ever sent.
4. Asks for a fixed JSON shape: up to three catalogue ids with a confidence each, or
   `not_food`.
5. Checks every id against the catalogue and drops any that is not in it. Free text from
   the model is never passed on, which also means words written in the photo cannot steer it.
6. Returns the matches. Does not store the image, and logs no image content.

A switch in a Firestore config document turns the feature off for everyone without an app
release, for a cost scare or a provider outage.

### Data

- `CookedMealEntry` gains an optional `servings` (a number). Existing entries have none and
  are not counted as eaten, so old data is never reinterpreted. No Firestore rule change is
  needed: the cooked-meal rule requires only `meal_id` and `cooked_at`.
- "So far today" counts only entries that have `servings`.

## Why Plus-only is a weak lock, and what covers it

The app has no server-side receipt check yet. The subscription document is shape-validated
only, so a determined person could mark themselves Plus. The function therefore does not
trust the tier for cost control: the daily limits above apply to every account, and a
billing alert on the project is part of release, not an afterthought.

## Privacy and the store

- **App Privacy.** A photo sent to a server only to answer the request, and not kept by us
  or the provider beyond that, may not count as "collected" under Apple's definition. That
  depends on the provider's retention terms for API traffic, which must be read and written
  down **before** the answers are chosen. Do not assume zero retention.
- **Third-party AI.** As I understand Apple's November 2025 guideline update, the app must
  say clearly when personal data goes to a third-party AI service and get explicit
  permission first. Confirm against the current guideline text at the time.
- `PrivacyInfo.xcprivacy`, the App Privacy table in `docs/APP_STORE_LISTING.md`, the privacy
  policy and the review notes move together, as the cooked-photo handoff already warns.
  An under-declaration and an over-declaration are both rejections.
- The review notes must tell the reviewer how to reach the feature, with the Plus test code.
- The camera and photo-library usage strings are already in `Info.plist`.

## Alternative considered: on-device

A small classifier running on the phone would be private, work offline and cost nothing per
use. It needs a labelled photo set for every dish, which we do not have; it adds to the app
download on a market where most phones are mid-range; and each new kitchen needs retraining.
It is a sound later step if the cloud route proves popular, with the cloud answers used as
the labels. Not the first version.

## Failure modes

- **No signal or a slow one.** Egypt is largely on metered mobile data. A 15 second limit,
  then the manual picker opens with a short message. Nothing is lost.
- **Not food, or a blurred photo.** A plain message and the manual picker.
- **A dish we do not have** (restaurant food, a regional variant). The fixed last row
  covers it. The app never forces a wrong dish.
- **Lookalike dishes** (stuffed vegetables, rice dishes, molokhia with different meats).
  Showing three choices is the answer, and the test below says which pairs to watch.
- **Provider outage, limit reached or the switch off.** The camera button explains and the
  manual way is always there.
- **A confident wrong answer.** The result always asks "is this right?" and the label says
  the calories are for the recipe, so a miss costs one tap.

## Testing

- **Accuracy test before any app work.** A set of real photographs, taken by people cooking
  the dishes, covering at least 30 widely cooked dishes, chosen by Menna, and 15 photos of each in ordinary
  home lighting. Report how often the right dish is first, and how often it is in the top
  three, plus the pairs it confuses. Proposed bar to build on: the right dish in the top
  three at least nine times in ten. The bar is a proposal for Menna to set.
  The drawn dish images in the repo are not usable for this, because they are not photographs.
- A script in `tools/dish_photo_eval/` runs the same set on every prompt or model change.
- Function tests with the model faked: unknown ids dropped, `not_food`, the limits, signed-out
  rejection, and that no profile data is in the request.
- Widget tests for the consent screen, the result screen at 375x812 in both languages, and
  the fall-through to the manual picker.
- The cost per photo, from the accuracy test, is checked against the daily ceiling before
  release.

## Not in this change

Estimating portion size from the photo, estimating calories from the image, recognizing
several dishes on one plate, barcode scanning, saving or sharing the photo, anything that
changes a dish's stored calories, and an on-device model.

## Open decisions for Menna

1. **Go or no go on the accuracy test.** It needs real photos of real dishes. Who cooks and
   photographs them, and is 15 photos of 30 dishes a fair first set?
2. **What "logged" means.** Today "mark as cooked" means made, not eaten, and records no
   portion. Proposed: only the camera flow records servings eaten, and "so far today" counts
   only those. The alternative is to add a portion question to every "mark as cooked".
3. **Billing plan.** Cloud Functions needs the pay-as-you-go plan on `molokheyaapp`. Is that
   acceptable, and what monthly ceiling should the billing alert use?
4. **Cloud first, or wait.** Cloud first is the proposal. Waiting for an on-device model
   delays the feature by a lot and starts with no training photos.
5. **Provider terms.** Someone reads the model provider's data-retention terms for API
   traffic and records them here before the App Privacy answers are chosen.
