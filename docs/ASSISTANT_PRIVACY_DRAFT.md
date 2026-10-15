# Assistant: privacy wording and store declarations (DRAFT, not applied)

Status: drafted 2026-10-15 for Menna's approval. **Nothing in this file has been applied to the app, the
landing pages, the store listings or `PrivacyInfo.xcprivacy`.** Applying it is a launch blocker for any
build with `ASSISTANT_URL` set; with it unset (the default) the assistant is off and no wording is needed.

Why this was not applied directly: the privacy screen and landing pages ship on the next build or deploy,
which would state that an assistant exists before it does, and `docs/APP_STORE_LISTING.md` already had
another session's uncommitted edits when this was written.

## What actually leaves the device

| Data | Sent when | Goes to | Stored by Molokheya? |
|---|---|---|---|
| The text the user types, and up to 8 earlier turns of that chat | Every assistant message | The Cloudflare Worker, then Anthropic | No |
| Firebase sign-in token (identifies the account to the Worker; not forwarded to Anthropic) | Every assistant message | The Cloudflare Worker (and Firestore, to check Molokheya+) | No |
| This week's plan as meal names and servings, calorie and macro totals, daily targets, goal name | Every message from a Molokheya+ user | The Cloudflare Worker, then Anthropic | No |
| Daily message counter keyed by account | Every message | Cloudflare Durable Object | Yes, one number per day |

Never sent: name, email, age, weight, height, allergies, dietary or religious preferences, photos, purchase
history.

## Anthropic retention (read 2026-10-15)

Source: Anthropic's privacy centre article "How long do you store my organization's data?"
(`privacy.claude.com/en/articles/7996866`). It says API inputs and outputs are automatically deleted from
Anthropic's backend within 30 days, with exceptions: longer retention you control, other agreed terms,
usage-policy enforcement (flagged content can be kept longer), and legal compliance.

**Not confirmed from that page, check before publishing:** whether API inputs are used to train models by
default (the page does not say), and whether the model used for Molokheya+ answers is a "Covered Model" with
its own review and retention rules.

## Proposed policy section: English ("AI assistant")

> If you use the assistant in the app, the messages you type are sent to Anthropic, which provides the AI
> service, so that it can write a reply. If you have Molokheya+, your current week's meal plan and your
> daily nutrition targets are sent with each message so the assistant can answer questions about them. We
> do not send your name, email address, age, weight, allergies or photos to the assistant. We do not store
> your conversations on our servers; they are kept on your device only while the app is open. Anthropic
> deletes the messages it receives through its API from its systems within 30 days, except where it must
> keep them for legal or safety reasons. Please do not type sensitive personal information into the
> assistant.

## Proposed policy section: Arabic (for Menna's review; match the register of the existing Arabic privacy page)

> لو استخدمت المساعد في التطبيق، الرسائل اللي بتكتبها بتتبعت إلى شركة Anthropic، وهي مزوّد خدمة الذكاء
> الاصطناعي، عشان تكتب الرد. ولو عندك ملوخية+، خطة الأسبوع الحالية وأهدافك الغذائية اليومية بتتبعت مع كل
> رسالة عشان المساعد يقدر يجاوب عن أسئلتك بخصوصها. إحنا مش بنبعت للمساعد اسمك ولا بريدك الإلكتروني ولا
> سنك ولا وزنك ولا الحساسية ولا الصور. ومش بنحفظ محادثاتك على خوادمنا؛ بتفضل على جهازك بس طول ما
> التطبيق مفتوح. شركة Anthropic بتمسح الرسائل اللي بتوصلها من خلال واجهتها البرمجية من أنظمتها في خلال
> 30 يوم، إلا لو محتاجة تحتفظ بيها لأسباب قانونية أو أمنية. من فضلك متكتبش معلومات شخصية حساسة
> للمساعد.

## Declarations to update after approval

| Where | Change |
|---|---|
| `app/lib/features/legal/privacy_policy_screen.dart` | Add the "AI assistant" section above, both languages |
| `landing/privacy.html` and the Arabic privacy page under `landing/ar/` | Same section |
| `docs/APP_STORE_LISTING.md`, App Privacy | Add "User Content: Other User Content" (assistant messages); for Molokheya+ also the plan data. Linked to the user: No. Used for tracking: No. Purpose: App Functionality. Note: processed by a third-party AI service |
| `docs/PLAY_STORE_LISTING.md`, Data safety | Same data types, shared with a third party for app functionality, not sold |
| `app/ios/Runner/PrivacyInfo.xcprivacy` | Matching `NSPrivacyCollectedDataTypes` entry; keep in sync with the App Store table |
| In the app | Already done in code: a permanent one-line notice above the chat input (`assistantNotice`) |

## Terms and consent

The app has no separate consent step for the assistant. The notice above the input is the only in-product
disclosure. If you want an explicit "I understand" step before the first message, say so and it becomes a
small follow-up.
