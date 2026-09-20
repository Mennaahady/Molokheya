# Draft: photo clauses for the Terms and the Privacy Policy

Drafted 2026-09-20, to unblock user photos on cooked meals (`a2f20ff`).

**Have this checked by a lawyer before it goes live.** It is written to be clear to a reader
rather than to be airtight, I am not qualified to give legal advice, and Egyptian law governs
these Terms. Notes for whoever reviews it are at the bottom.

Nothing is blocking today: photos shipped private-only, readable by the uploading account and
nobody else, and `storage.rules` says in its own comments that nothing should be loosened
until this clause exists. That was deliberate. This is the thing that unlocks the next stage.

---

## The recommendation you should decide on first

**Do not take a blanket marketing licence at sign-up.** The industry-standard move is a broad
"you grant us a worldwide, perpetual, royalty-free licence to use your content" paragraph
that everyone accepts and nobody reads. It would be the easy option and I think it is the
wrong one here, for three reasons.

1. **It contradicts the product.** Molokheya's whole pitch is no shortcuts and no tricks.
   Harvesting rights to family photos through a clause in a document nobody reads is exactly
   the kind of thing the brand positions against.
2. **It is weak consent under the law that governs you.** Egypt's Personal Data Protection
   Law requires explicit consent through a clear affirmative action, not implied or presumed
   agreement, and it must be withdrawable. A buried blanket licence is the opposite shape.
3. **Family meal photos contain other people.** Faces, hands, children, a kitchen. Those
   people are not your users and cannot consent through your Terms no matter what they say.

So the draft below grants only what the private feature actually needs, and treats any public
use as a separate, specific, revocable yes given at the moment of sharing.

---

## 1. Terms of Service, section 5

Replaces the current section 5 in `landing/terms.html`. Keeps the existing first paragraph
and adds the rest, so no other section needs renumbering.

```html
      <h2>5. Your Content and Data</h2>
      <p>You are responsible for the accuracy of the information you enter (profile details, weight log entries, preferences). We use it only to power the features you've chosen to use, as described in our Privacy Policy.</p>

      <p>You can attach a photo to a meal you log as cooked. Those photos stay yours. Uploading one does not transfer any ownership to us.</p>

      <p>By uploading a photo you give us permission to store it and show it back to you inside the app, which is what the feature needs in order to work. That permission covers nothing else. Your cooking photos are private by default, visible only to your own account.</p>

      <p>We will not publish your photo, show it to other users, or use it in any post, promotion, or marketing material unless you separately agree to that, for that specific photo, at the moment you choose to share it. You can change your mind at any time by contacting us, and we will stop using it from then on. We cannot recall copies that other people have already saved or reshared.</p>

      <p>Only upload photos you took yourself or otherwise have the right to use. Do not upload a photo showing another person unless they are content for you to share it. Do not upload anything unlawful, offensive, or unrelated to the meal you are logging. Any photo you offer for public use is reviewed before it appears anywhere, and we may decline or remove one at our discretion.</p>

      <p>Deleting a cooked-meal entry deletes its photo. Deleting your account removes your photos along with the rest of your data, as described in our Privacy Policy.</p>
```

## 2. Privacy Policy

This is the part that actually carries the legal weight for images, because a photograph of
an identifiable person is personal data about that person.

**Section 1, Information We Collect.** Add:

```html
      <p><strong>Photos you choose to add.</strong> If you attach a photo to a meal you log as cooked, we store that photo. Before it leaves your device it is re-encoded, which strips the metadata a camera embeds, including the GPS coordinates that would otherwise record where the photo was taken. We never receive that location. Adding a photo is always optional and a meal logs perfectly well without one.</p>
```

**Section 3, Where Your Data Is Stored.** Add:

```html
      <p>Cooking photos are stored in Firebase Storage, part of the same Google infrastructure as the rest of your data, under access rules that permit only your own account to read them.</p>
```

**Section 6, Data Retention.** Add:

```html
      <p>A cooking photo is deleted when you delete the cooked-meal entry it belongs to, and all of your photos are deleted when you delete your account.</p>
```

## 3. In-app consent wording, for when sharing is built

Not needed yet. Shown at the moment of sharing one specific photo, never at sign-up, with
declining as the neutral default rather than the discouraged one.

> **Share this photo of {dish}?**
>
> If you agree, we may show it in the app and on Molokheya's social accounts. No name is
> attached unless you add one. You can ask us to stop using it at any time.
>
> `[ Not now ]`  `[ Share this photo ]`

Record the consent against that photo: what was agreed, and when. Consent you cannot evidence
is consent you do not have.

---

## Notes for the lawyer

- **Governing law is Egypt** (Terms section 11). The relevant statute is the Personal Data
  Protection Law, Law 151 of 2020. Its Executive Regulations were issued in November 2025
  with a one-year grace period, so full enforcement is expected around October 2026. Please
  confirm the current position, since that date is imminent.
- The draft deliberately avoids a blanket content licence and uses per-photo, withdrawable
  consent instead. Please confirm that is sufficient for the intended uses, which are
  in-app display to other users and organic social posts, and advise separately if paid
  advertising is ever contemplated, as that may warrant a signed release.
- **Third parties in photographs** are the real exposure. A user can consent for themselves
  but not for a relative whose face appears in the frame. The draft addresses this by asking
  users not to upload photos of others without their agreement, which places the obligation
  on the user. Please advise whether that is adequate or whether public sharing should be
  restricted to photos with no identifiable people.
- The Terms already require users to be at least 16 (section 2), which sits above the
  under-15 guardian-consent threshold in the PDPL.
- Firebase stores data on Google infrastructure outside Egypt. The Privacy Policy already
  addresses storage location generally; please confirm photos need nothing further.
- We keep no copy after deletion and there is no backup retention window to disclose.
