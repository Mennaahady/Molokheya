# Assistant: policy edits, consent text and store declarations (applied 2026-11-08)

Status: APPLIED to the app and landing pages on 2026-11-08 on branch assistant-consent (not deployed, not published). Store forms (App Privacy, Data safety) still need doing by hand in each console.

## Sources checked

- **Training:** Anthropic Commercial Terms, Section B (anthropic.com/legal/commercial-terms): "Anthropic may
  not train models on Customer Content from Services." Customer Content covers inputs and outputs.
- **Retention:** Anthropic privacy centre article "How long do you store my organization's data?": API inputs
  and outputs are deleted from Anthropic's backend within 30 days, with exceptions (legal compliance, usage
  policy enforcement, agreed terms).
- **Apple Guideline 5.1.2(i):** "You must clearly disclose where personal data will be shared with third
  parties, including with third-party AI, and obtain explicit permission before doing so." This is why the
  consent step below is required for iOS, not optional.

## What the live policy says that the assistant would contradict

| Where | Live wording | Problem |
|---|---|---|
| Policy intro | "built on Firebase; we don't use advertising networks or third-party analytics" | True, but incomplete once Cloudflare and Anthropic are involved |
| Section 1, nutrition profile | "…it is never shared or sold." The same list names "goal" as profile data | The assistant would send plan, targets and (today) goal to a third party |
| Section 4 | "The only parties involved are the ones needed to run the app itself: Firebase/Google Cloud, Sign in with Apple, Google Play or the App Store" | Anthropic and Cloudflare are missing |
| Section 8 | "…used only to power the app's planning and tracking features described above" | Needs the assistant added |
| Terms, third-party services | no mention of AI | Needs an AI-answers disclaimer |

**Code change made 2026-10-17 (uncommitted):** `goal` is no longer sent in the Plus snapshot (it is on the profile list in
section 1 and adds little to answers). The snapshot then carries only the plan (meal names, portions),
day totals and daily targets. A test guards it (`assistant_snapshot_test.dart`). The one-time consent dialog from the section below is also built (`assistant_consent.dart`, the panel, EN and AR strings) and tested.

The Arabic below is Modern Standard Arabic, matching the register the app's legal screens use (see the comment
at the top of `legal_content.dart`), not the colloquial the assistant itself speaks.

## Edits to the in-app and landing privacy policy

Update "Last updated" to the publishing date.

### Intro (add one sentence)

EN: *…and we never sell your data. If you choose to use the optional in-app assistant, your messages are
processed by Cloudflare and Anthropic as described below.*

AR: وإذا اخترت استخدام المساعد الاختياري داخل التطبيق، فإن رسائلك تُعالَج عبر Cloudflare وAnthropic على النحو
الموضح أدناه.

### 1. Information We Collect

Replace the last sentence of the nutrition-profile paragraph.

EN: *We treat it as sensitive and never sell it. It is not shared with anyone, except in the one case
described under "Assistant messages" below.*

AR: ونتعامل معها بوصفها معلومات حساسة، ولا نبيعها أبدًا، ولا نشاركها مع أي جهة إلا في الحالة الوحيدة الموضحة
تحت بند "رسائل المساعد" أدناه.

Add a new paragraph before "What we don't collect".

EN: *Assistant messages (only if you use the assistant): the questions you type. We do not store them on our
servers or in your account; they are kept on your device only while the app is open. To answer, each message
is sent to our assistant service. If you are a Molokheya+ member, it is sent together with your current
week's meal plan (meal names and portions) and your daily calorie and nutrition targets, so the assistant can
answer questions about them. We never send your name, email address, age, sex, height, weight, allergies or
preferences. To enforce daily message limits we keep one number per account per day: how many messages were
used.*

AR: رسائل المساعد (فقط إذا استخدمت المساعد): الأسئلة التي تكتبها. ولا نخزّنها على خوادمنا ولا في حسابك؛ بل
تبقى على جهازك فقط ما دام التطبيق مفتوحًا. وللإجابة تُرسَل كل رسالة إلى خدمة المساعد لدينا. وإذا كنت من
مشتركي ملوخية+ فإنها تُرسَل مع خطة وجباتك للأسبوع الحالي (أسماء الوجبات والحصص) وأهدافك اليومية من السعرات
والعناصر الغذائية، كي يتمكن المساعد من الإجابة عن أسئلتك بشأنها. ولا نرسل أبدًا اسمك أو بريدك الإلكتروني أو
عمرك أو جنسك أو طولك أو وزنك أو حساسياتك أو تفضيلاتك. ولتطبيق الحد اليومي للرسائل نحتفظ برقم واحد لكل حساب
في كل يوم: عدد الرسائل المستخدمة.

### 2. How We Use Your Information

Append.

EN: *If you choose to use the assistant, we use your messages, and the plan data described above, only to
answer you.*

AR: وإذا اخترت استخدام المساعد، فإننا نستخدم رسائلك وبيانات الخطة الموضحة أعلاه فقط للإجابة عنك.

### 3. Where Your Data Is Stored

Append.

EN: *If you use the assistant, your messages pass through a service we run on Cloudflare and are processed by
Anthropic. Both may process data in regions outside Egypt; by using the assistant, you consent to this
transfer.*

AR: وإذا استخدمت المساعد، فإن رسائلك تمر عبر خدمة نشغّلها على Cloudflare وتُعالَج لدى Anthropic. وقد يعالج
كلاهما البيانات في مناطق خارج مصر؛ وباستخدامك المساعد فإنك توافق على هذا النقل.

### 4. Who We Share Data With

Replace the second sentence.

EN: *The only parties involved are the ones needed to run the app itself: Firebase/Google Cloud (our backend
infrastructure and, if used, Google Sign-In), Sign in with Apple, Google Play or the Apple App Store (who
process your Molokheya+ payment and tell us only your subscription status, never your payment details), and,
only if you use the optional assistant, Cloudflare (which runs our assistant service) and Anthropic (the AI
service that writes the replies). Anthropic's terms state that it may not train its models on the content we
send it, and Anthropic deletes messages it receives through its API from its systems within 30 days, except
where it must keep them for legal or safety reasons. We may also disclose information if legally required to
do so.*

AR: والأطراف الوحيدة المعنية هي تلك اللازمة لتشغيل التطبيق نفسه: Firebase وسحابة جوجل (بنيتنا الخلفية،
وتسجيل الدخول بجوجل إن استُخدم)، وتسجيل الدخول بأبل، وجوجل بلاي أو متجر تطبيقات أبل (اللذان يعالجان دفعة
ملوخية+ ولا يبلغاننا إلا بحالة اشتراكك، لا ببيانات دفعك أبدًا)، وكذلك، فقط إذا استخدمت المساعد الاختياري،
Cloudflare (التي تشغّل خدمة المساعد لدينا) وAnthropic (خدمة الذكاء الاصطناعي التي تكتب الردود). وتنص شروط
Anthropic على أنه لا يجوز لها تدريب نماذجها على المحتوى الذي نرسله إليها، وهي تحذف الرسائل التي تصلها عبر
واجهتها البرمجية من أنظمتها خلال 30 يومًا، إلا ما يلزمها الاحتفاظ به لأسباب قانونية أو أمنية. وقد نفصح عن
معلومات أيضًا إذا ألزمنا القانون بذلك.

### 6. Data Retention

Append.

EN: *We do not keep your assistant conversations. The daily message count is a single number per account that
is overwritten the next day.*

AR: ولا نحتفظ بمحادثاتك مع المساعد. وعدد الرسائل اليومي رقم واحد لكل حساب يُستبدل في اليوم التالي.

### 8. Health Information Note

Replace the first sentence.

EN: *Nutrition profile and progress data you enter is used only to power the app's planning and tracking
features described above and, if you choose to use the assistant, the plan and daily targets derived from it
are sent to the assistant as described in section 4.* Then add at the end: *The assistant's answers are
generated by AI, may be wrong, and are not medical advice.*

AR: تُستخدم بيانات الملف الغذائي والتقدم التي تدخلها فقط لتشغيل مميزات التخطيط والتتبع الموضحة أعلاه، وإذا
اخترت استخدام المساعد فإن الخطة والأهداف اليومية المشتقة منها تُرسَل إليه على النحو الموضح في البند ٤. ثم
تُضاف في النهاية: وتُولَّد إجابات المساعد بالذكاء الاصطناعي، وقد تكون خاطئة، وليست نصيحة طبية.

## Edit to the Terms of Service (third-party services)

EN: *The in-app assistant is powered by a third-party AI service. Its answers are generated automatically, may
be inaccurate or incomplete, and are not medical, nutritional or dietary advice. Check recipes and
ingredients yourself, especially if you have allergies.*

AR: يعمل المساعد داخل التطبيق بخدمة ذكاء اصطناعي من طرف ثالث. وتُولَّد إجاباته تلقائيًا، وقد تكون غير دقيقة
أو غير مكتملة، وليست نصيحة طبية أو غذائية. تحقق بنفسك من الوصفات والمكونات، خاصة إذا كانت لديك حساسية.

## One-time consent before the first assistant message (required for iOS)

Shown once per account on this device, before the first message is sent. Not "Not now" means the panel stays
closed and nothing is sent. The choice is remembered; Settings should let the user withdraw it.

EN title: *Use the Molokheya assistant?*
EN body: *To answer, your messages are sent to Anthropic, an AI company, through our service. If you have
Molokheya+, your meal plan and daily targets are sent too. We don't send your name, email, age, weight or
allergies, and we don't keep your conversations. Please don't type anything private.*
EN buttons: *Agree and continue* / *Not now*

AR title: *استخدام مساعد ملوخية؟*
AR body: للإجابة، تُرسَل رسائلك إلى شركة Anthropic، وهي شركة ذكاء اصطناعي، عبر خدمتنا. وإذا كنت من مشتركي
ملوخية+ فتُرسَل أيضًا خطة وجباتك وأهدافك اليومية. ولا نرسل اسمك أو بريدك الإلكتروني أو عمرك أو وزنك أو
حساسياتك، ولا نحتفظ بمحادثاتك. من فضلك لا تكتب أي معلومات خاصة.
AR buttons: موافق ومتابعة / ليس الآن

This replaces the permanent one-line notice's job of disclosure. The one-line notice can stay as a reminder.

## Store declarations (apply only when a build with the assistant is released)

| Where | Change |
|---|---|
| App Store Connect, App Privacy | Add the assistant messages as user content, and for Molokheya+ the plan and targets, collected for app functionality, not used for tracking. Whether it is "linked to the user" is your call: the text itself carries no identity, but the account is used to enforce the daily cap. If unsure, answer more cautiously. |
| Google Play, Data safety | Add the same data. Play distinguishes a service provider processing data for you from "sharing"; read the help text beside the question and choose the closest category. |
| `app/ios/Runner/PrivacyInfo.xcprivacy` | Matching entry, and keep `docs/APP_STORE_LISTING.md` in step (it says these must match exactly). Needs a new build. |
| `docs/PLAY_STORE_LISTING.md` | Data safety notes |
| `app/lib/l10n` strings `aboutBodyPrivacy` | Read the full line first: it says profile and progress data "stay private", which needs the same carve-out |

## Timing

- **Android:** a build with the assistant can go into the same testing track at any time. A new build reaches
  the opted-in testers as an ordinary update, so it does not restart the 14-day clock (the clock counts
  testers, not builds). Apply the policy edits, consent step and Data safety changes first.
- **iOS:** leave the build in review alone. After approval, ship the assistant as the next version.

## In-app reporting (added 2026-11-08)

Google Play's AI-generated content policy requires an in-app way to report offensive output without leaving the app. Each assistant reply now has a "Report this answer" action. The form (reason, optional 300-character note) is drawn inside the assistant panel, because the panel sits above the app's Navigator and cannot push a dialog.

- **Stored:** one document per report in the Firestore collection `assistantReports`: uid, the user's question, the reply, the reason, the note, the language, a server timestamp. Create-only for signed-in users; nobody can read, edit or delete one from the app. Read them in the Firebase console. `firestore.rules` must be deployed for reporting to work (`firebase deploy --only firestore:rules`).
- **Policy wording applied:** privacy section 1 (assistant messages) and section 6 (retention) now say a report the user chooses to send is kept until reviewed. The consent text still says conversations are not kept, which stays true because a report is a separate, deliberate act.
- **Delete reports** on request from the console; they are tied to the uid.
