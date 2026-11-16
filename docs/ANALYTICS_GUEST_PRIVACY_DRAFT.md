# Analytics and guest mode: policy edits and store declarations (draft, 2026-11-12)

Status: DRAFT. Nothing here is applied to the app, the landing pages or the stores. Apply it on the same branch and day as the 1.0.1 release, and publish the website pages only when the build is out. Ask a lawyer to read it before release if you can; I am not one.

Why it is needed: the live policy says Molokheya uses "no third-party analytics" and no "analytics SDK". Version 1.0.1 adds Firebase Analytics (a Google analytics SDK) and guest accounts. Separately, **the website already uses Google Analytics (GA4, tag G-KWGSL5C8GG)**, so the website privacy page is inaccurate today, before 1.0.1. Fix the website pages first (section F).

## What the build actually does (what the text must match)

- Firebase Analytics events: language chosen, guest started, sign-up started, sign-up or sign-in completed, account linked, screen views (screen name only, ids removed), meal added to the plan, Molokheya+ screen opened, promo code redeemed, purchase started, assistant opened. Plus Firebase's own first open and session start.
- No email, name, uid, search text, assistant messages or health data in any event.
- Each event is tied to a random app-instance identifier plus device and app information Firebase collects itself (device model, OS version, app version, language, approximate country from IP).
- Advertising off: the Android advertising ID permission is removed and ad-ID collection and ad personalisation are disabled in the manifest; iPhone ad-personalisation signals are disabled in Info.plist. On iPhone, Firebase may still use the app-vendor identifier (IDFV).
- Guest = a Firebase anonymous account. It holds the plan, shopping list and favourites only. Guests cannot use Molokheya+, promo codes or the assistant (both Workers refuse anonymous tokens). Creating an account links it to the guest's uid, so the data is kept.

## A. Privacy Policy, in the app (`app/lib/features/legal/legal_content.dart`) and on the website

### A1. Intro (`privacyPolicyIntro`)

English:

> This Privacy Policy explains what information Molokheya collects, why, and how it's handled. Molokheya is built on Firebase. We don't use advertising networks and we never sell your data. To understand which parts of the app people use and where they get stuck, we use Google Analytics for Firebase to count usage events, as described below. If you choose to use the optional in-app assistant, your messages are processed by Cloudflare and Anthropic as described below.

Arabic:

> توضح سياسة الخصوصية هذه ما تجمعه ملوخية من معلومات، ولماذا، وكيف يتم التعامل معها. ملوخية مبني على Firebase؛ ونحن لا نستخدم شبكات إعلانية ولا نبيع بياناتك أبدًا. وكي نفهم أي أجزاء التطبيق يستخدمها الناس وأين يتعثرون، نستخدم Google Analytics for Firebase لعدّ أحداث الاستخدام، على النحو الموضح أدناه. وإذا اخترت استخدام المساعد الاختياري داخل التطبيق، فإن رسائلك تُعالَج عبر Cloudflare وAnthropic على النحو الموضح أدناه.

### A2. Section 1, "Information We Collect": two new paragraphs, placed before "What we don't collect"

English:

> Usage analytics: we use Google Analytics for Firebase to understand how the app is used. It records events such as the app being opened, the language you choose, the screens you visit, when you start creating an account, add a meal to your plan or open the Molokheya+ screen, and whether a promo code or a purchase was started or completed. Each event is linked to a random identifier for your installation of the app, together with basic device and app information: device model, operating system version, app version, language and approximate country. We do not put your name, email address, search text, assistant messages or health information in an event. Advertising identifiers and ad personalisation are switched off for analytics.
>
> Guest use: you can use Molokheya as a guest, without an email address. A guest account is an anonymous account that keeps only your plan, shopping list and favourites for that device. Guests cannot use Molokheya+ purchases, promo codes or the assistant until they create an account. If you create an account, your guest data is kept and joined to it. If you sign out as a guest, you can no longer reach that guest data.

Arabic:

> تحليلات الاستخدام: نستخدم Google Analytics for Firebase لنفهم كيف يُستخدم التطبيق. وهو يسجّل أحداثًا مثل فتح التطبيق، واللغة التي تختارها، والشاشات التي تزورها، وبدء إنشاء حساب، وإضافة وجبة إلى خطتك، وفتح شاشة ملوخية+، وما إذا كان رمز العرض أو عملية الشراء قد بدأ أو اكتمل. ويرتبط كل حدث بمعرّف عشوائي لنسختك من التطبيق، مع معلومات أساسية عن الجهاز والتطبيق: طراز الجهاز، وإصدار نظام التشغيل، وإصدار التطبيق، واللغة، والدولة التقريبية. ولا نضع اسمك أو بريدك الإلكتروني أو نص البحث أو رسائل المساعد أو معلوماتك الصحية في أي حدث. ومعرّفات الإعلانات وتخصيص الإعلانات معطّلة في التحليلات.
>
> الاستخدام كضيف: يمكنك استخدام ملوخية كضيف دون بريد إلكتروني. حساب الضيف حساب مجهول يحفظ فقط خطتك وقائمة تسوقك ووصفاتك المفضلة على ذلك الجهاز. ولا يستطيع الضيف استخدام اشتراك ملوخية+ أو رموز العروض أو المساعد حتى ينشئ حسابًا. وإذا أنشأت حسابًا فتُحفظ بيانات الضيف وتُربط به. وإذا خرجت كضيف فلن تتمكن بعد ذلك من الوصول إلى بيانات الضيف.

### A3. Section 1, last paragraph ("What we don't collect"): replace the analytics clause

English, replace "...or use any advertising or analytics SDK to track your behavior in the app or across other apps and websites." with:

> What we don't collect: we don't track your precise location, access your contacts or camera, or use advertising SDKs. We don't use the analytics described above to follow you across other apps and websites.

Arabic, replace the matching sentence with:

> ما لا نجمعه: لا نتتبع موقعك الدقيق، ولا نصل إلى جهات اتصالك أو الكاميرا، ولا نستخدم أدوات إعلانية. ولا نستخدم التحليلات الموضحة أعلاه لتتبعك عبر تطبيقات ومواقع أخرى.

(Check the camera wording against the cooked-photo feature: the app asks for the camera and photo library to attach a cooking photo. The existing sentence already says "access your contacts or camera", which is not quite right for that feature. Reword to "except the photos you choose to attach".)

### A4. Section 2, "How We Use Your Information": add at the end

English:

> We use usage analytics only to understand and improve the app: which features are used, where people leave, and how well the app performs.

Arabic:

> نستخدم تحليلات الاستخدام فقط لفهم التطبيق وتحسينه: أي المميزات تُستخدم، وأين يغادر الناس، ومدى جودة أداء التطبيق.

### A5. Section 4, "Who We Share Data With": add Google Analytics

English, add after "Firebase/Google Cloud (...)":

> Google (through Google Analytics for Firebase), which receives the usage events described above and processes them for us,

Arabic:

> وGoogle (عبر Google Analytics for Firebase) التي تتلقى أحداث الاستخدام الموضحة أعلاه وتعالجها لصالحنا،

### A6. Section 6, "Data Retention": add

English:

> Usage analytics are kept for the retention period set in Google Analytics, currently 14 months, and then deleted. Guest accounts that have not been used are cleaned up from time to time.

Arabic:

> تُحفظ تحليلات الاستخدام طوال مدة الاحتفاظ المحددة في Google Analytics، وهي حاليًا ١٤ شهرًا، ثم تُحذف. وتُنظَّف حسابات الضيوف غير المستخدمة من وقت لآخر.

(Only write "14 months" and "cleaned up" if you set them: GA4 data retention is under Admin, Data settings, Data retention; and there is currently no automatic cleanup of abandoned guest data, see `docs/NEXT_BUILD_FIXES.md`. Do not promise what is not done.)

## B. Terms of Service, "2. Eligibility and Accounts": add

English:

> You can also use Molokheya as a guest without creating an account. Some features, including Molokheya+, promo codes and the assistant, need an account. A guest's plan is kept only for that guest account on that device and cannot be recovered after the guest signs out.

Arabic:

> يمكنك أيضًا استخدام ملوخية كضيف دون إنشاء حساب. وتحتاج بعض المميزات، ومنها ملوخية+ ورموز العروض والمساعد، إلى حساب. وتُحفظ خطة الضيف لحساب الضيف على ذلك الجهاز فقط، ولا يمكن استرجاعها بعد أن يخرج الضيف.

## C. Consent wording for guests

No checkbox. The guest button is followed by "By continuing you accept the Terms of Service and Privacy Policy" with both links (built, strings `authGuestNoticeLead`). Keep it.

## D. Google Play, Data safety form

Add:

| Data type | Collected | Shared | Purpose | Optional |
|---|---|---|---|---|
| App activity, App interactions | Yes | No (Google processes it as our service provider) | Analytics | No (not user-controllable in the app) |
| Device or other IDs (app instance ID) | Yes | No | Analytics | No |
| App info and performance, Diagnostics | No (no Crashlytics) | | | |

Also: data is encrypted in transit (yes); users can request deletion (yes, in-app and on the website). The Advertising ID declaration in Play Console, App content, stays **No**: the AD_ID permission is removed in the manifest.

## E. App Store, App Privacy answers

Add: Usage Data, Product Interaction: collected, for Analytics, not linked to the user's identity, not used for tracking. Identifiers, Device ID: collected, for Analytics, not linked to identity, not used for tracking. (Firebase does not set a user id; do not add one without changing this.) App Tracking Transparency stays not needed: nothing is used to track across other companies' apps and websites.

## F. Website (`landing/privacy.html`, `landing/ar/privacy.html`) today

The site loads Google Analytics (tag G-KWGSL5C8GG). The page currently says "no third-party analytics" in the description (lines 7 and 19), the intro (line 36) and the closing sentence of the collection section (line 54). Replace with a website paragraph:

English:

> Website analytics: this website uses Google Analytics to count visits and see which pages and links are used, for example how many people reach the Google Play button. It uses cookies and records your approximate location (city or country), device and browser, the page you came from and the pages you view. We do not use it for advertising.

Arabic:

> تحليلات الموقع: يستخدم هذا الموقع Google Analytics لعدّ الزيارات ومعرفة الصفحات والروابط المستخدمة، مثل عدد من يصلون إلى زر Google Play. ويستخدم ملفات تعريف الارتباط ويسجّل موقعك التقريبي (المدينة أو الدولة) والجهاز والمتصفح والصفحة التي جئت منها والصفحات التي تشاهدها. ولا نستخدمه للإعلانات.

And change the meta descriptions from "no third-party analytics" to "no advertising networks, and your data is never sold". For visitors in the EU or UK a cookie consent banner would be needed; for Egypt a notice plus this text is the minimum, so ask a lawyer whether a consent banner is wanted.

## G. Firebase and Google Analytics settings to match the text

1. Google Analytics, Admin, Data settings, Data retention: set event data retention to 14 months.
2. Admin, Data collection: turn off Google signals; turn off ad personalisation for the property.
3. Firebase, Project settings, Integrations: check Google Analytics sharing with Google products is off for advertising.
4. Firebase Authentication, Sign-in method: enable Anonymous (needed for guest mode).

## H. Order of work

1. Today: publish the website changes in F (the site is already collecting analytics).
2. With 1.0.1: A, B, the store forms D and E, and the settings in G, all before the build goes to review.
