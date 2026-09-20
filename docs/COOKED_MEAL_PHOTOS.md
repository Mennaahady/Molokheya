# Cooked-meal photos: what shipped, what blocks it, what comes next

Stage one shipped on 2026-09-20 across three commits: `a2f20ff` (pipeline, rules, model,
repository), `124208e` (UI), `2d5275d` (dialog test). `flutter analyze` is clean and the
suite passes.

This file is the handoff. It exists because the feature is **built but inert**: it cannot
work in any build until somebody clicks a button in the Firebase console, and that person
is Menna.

---

## Why this feature exists

Every dish in the app looked like every other dish, because there is no food photography
anywhere in it. Three separate attempts at drawing our way out of that were built and
abandoned, the last on 2026-09-20 (`e5728c9`, reverted by `72f0cee`; the two older corpses
removed in `cea2b83`). The objection is to the whole category of generated dish imagery, so
a better generator does not help.

Real photographs are the answer, and the best moment to ask for one is the moment the
"Mark as cooked" button is already being pressed, with the food in front of the person.
Cookpad built 60 million users on exactly this.

**Settled and not an open question:** a dish with no photo gets type, the category colour,
or empty space. Never a drawing of the food.

---

## The blocker

**Firebase Storage has never been provisioned on `molokheyaapp`.**

```
npx firebase-tools deploy --only storage --project molokheyaapp
Error: Firebase Storage has not been set up on project 'molokheyaapp'.
```

`storage.rules` and the `storage` block in `firebase.json` are committed and correct. They
cannot deploy until someone opens
<https://console.firebase.google.com/project/molokheyaapp/storage> and clicks **Get Started**.

**The bucket location it asks for is permanent.** Pick a region near Egypt
(`europe-west1` or `me-central1`) rather than accepting a US default: egress latency and
cost are paid on every photo read for the life of the project, and Android is 88% of the
Egyptian market, much of it mid-range on metered data.

Deploy the rules in the same pass. A fresh bucket starts on Firebase's permissive default
rules; ours are default-deny with a single owner-only path.

Until this is done the feature is inert in every build, Android, iOS and web: the UI is
there and the cook still logs fine, but every upload fails.

---

## What was built

### The privacy guarantee

`app/lib/core/images/cooked_photo_processor.dart` decodes to pixels and re-encodes rather
than calling a native compressor with a "strip metadata" flag. These are photographs taken
inside people's homes and phone cameras write GPS into them, so the guarantee that a home
address cannot ride along has to be structural, not a plugin option we are trusting.

`app/test/cooked_photo_processor_test.dart` builds a JPEG carrying real GPS tags, asserts
the fixture genuinely carries them, then asserts the output has no EXIF segment at all,
scanning the raw bytes for the `Exif\0\0` APP1 signature rather than asking the same library
that wrote them.

The ICC colour profile **is** kept, deliberately, and a test pins that. It carries colour
primaries and nothing else, never location, and dropping it would leave wide-gamut phone
photos visibly washed out. If that test starts failing, someone has changed the trade rather
than found a leak.

Orientation is baked into the pixels *before* the strip. Dropping EXIF also drops the
orientation tag, so without this every portrait photo from a phone held normally would
upload sideways.

### Size and cost

Long edge capped at 1280px, quality ladder targeting a few hundred KB, yuv420 chroma. A
camera original is never uploaded.

### Storage and rules

- Path: `users/{uid}/cooked/{entryId}.jpg`, owner-only read and write.
- Size cap and image content type enforced **in the rules**, not only client-side.
- `create, update` and `delete` are separate rules on purpose: on a delete
  `request.resource` is null, so a combined `allow write` guarded by a validator fails
  closed and the object can never be removed.

`firestore.rules` gained the same split for `cookedMeals`, which fixes a pre-existing bug:
**entries could never be deleted at all**, because `isValidCookedMeal()` failed on its first
field access during a delete. `progressEntries` still has this bug and its comment claims
otherwise; out of scope here, worth someone's time.

`photo_path` is validated to be *this* entry's own object in *this* user's own folder, so an
entry can never be made to point at somebody else's photo.

### Why a path and not a download URL

`CookedMealEntry.photoPath` stores the Storage object path. A Firebase download URL carries
a token granting read to anyone holding the link, which would quietly turn a private photo
into a shareable one the moment the string escaped. Reads go through `Reference.getData`,
which carries the user's auth and re-evaluates the rules on every read.

### UI

The offer lives in `MarkCookedDialog` and nowhere else. That is the one moment all three
logging paths already funnel through, so `meal_card.dart`, `meal_detail_screen.dart` and
`planned_meal_card.dart` were never touched, which also kept this work clear of three other
sessions editing those files at the time.

The entry is written *before* the dialog opens, so the photo is offered on top of a cook
that is already saved. A failed upload costs the photo and nothing else. Dismissing the
dialog mid-upload lets the upload finish rather than cancelling it.

Photos show on history rows and on the meal-detail cooked card. Deleting an entry deletes
the photo first, then the document: the other order would leave a file nothing points at,
invisible to the user and still billed.

---

## Open decision for Menna

**"Cook again" moved from a visible button into the history row's overflow menu.** A widget
test at 375x812 caught why: it took 165 of the row's 315 points, which left the text column
24 and crushed the star rating into a 56px overflow once a photo competed for the same line.
It does exactly what tapping the row already does.

If she wants it back as a visible button, the row needs restructuring into two lines.

---

## Not verified by hand

The photo round trip has never been exercised on a real device or in a browser. There is no
bucket to upload to, and canvas clicks would not register on the language chooser during the
attempt. Seven widget tests cover the real widgets instead.

**Once Storage exists, someone should take a real photo on a real phone and confirm the
stored object carries no GPS tag.** The test proves the pipeline; a device run proves the
pipeline is what the picker actually feeds.

---

## Stage two, in dependency order

1. **The terms clause.** `docs/PHOTO_TERMS_DRAFT.md` is a draft awaiting a lawyer. Nothing
   can appear publicly or in marketing until it is reviewed and accepted by users. **This
   gates everything below it.**
2. **Moderation and reporting.** No public surface should exist before this.
3. **Public or shared visibility.**
4. **Choosing a hero photo per dish.**

### For whoever does SEO and social

This pool is what eventually solves the no-photography problem for recipe pages and social
cards. Until item 1 lands, **do not reach for a user photo for an og-card, a recipe page or
a social post.** Private means private.

### Possible follow-up, not urgent

History downloads the full ~1280px image (~250KB) to fill a 56px square. Uploading a second
small thumbnail alongside each photo would cut egress substantially, which matters on a
metered-data market.
