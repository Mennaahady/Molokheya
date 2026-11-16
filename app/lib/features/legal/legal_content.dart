import 'legal_document_screen.dart';

/// The contact address for legal and privacy requests.
///
/// Keep this address in sync with the public legal pages.
const String legalContactEmail = 'support@molokheya-app.com';

/// The Arabic here is Modern Standard, not the Egyptian dialect the rest of
/// the app's copy uses. Dialect is right for a recipe step or a caption and
/// wrong for a contract: these clauses have to read as binding, and a
/// reader comparing them against the English needs the register to match.
String legalLastUpdated(String languageCode) => languageCode == 'ar'
    ? 'آخر تحديث: 8 نوفمبر 2026'
    : 'Last updated: November 8, 2026';

String termsOfServiceIntro(String languageCode) => languageCode == 'ar'
    ? 'تحكم شروط الاستخدام هذه ("الشروط") استخدامك لتطبيق ملوخية، وهو تطبيق مصري '
        'للتخطيط للوجبات، بما في ذلك مميزاته المجانية واشتراك ملوخية+ الاختياري. '
        'بإنشائك حسابًا أو باستخدامك التطبيق، فإنك توافق على هذه الشروط. إذا كنت لا '
        'توافق عليها، فيرجى عدم استخدام التطبيق.'
    : 'These Terms of Service ("Terms") govern your use of Molokheya, an Egyptian '
        'meal-planning app, including its free features and the optional Molokheya+ '
        'subscription. By creating an account or using the app, you agree to these '
        'Terms. If you do not agree, please do not use the app.';

final List<LegalSection> termsOfServiceSections = [
  const LegalSection(
    '1. The Service',
    'Molokheya lets you browse Egyptian recipes, build a weekly meal plan, and '
        'generate a shopping list, free for anyone with an account. Molokheya+ is '
        'an optional paid subscription that adds a personalized nutrition profile, '
        'calculated calorie and macro targets, an automatically generated and '
        'adaptive weekly meal plan, ingredient substitutions, and progress tracking.',
    '١. الخدمة',
    'يتيح لك ملوخية تصفح وصفات مصرية، وبناء خطة وجبات أسبوعية، وإنشاء قائمة تسوق، '
        'وذلك مجانًا لأي شخص لديه حساب. أما ملوخية+ فهو اشتراك مدفوع اختياري يضيف '
        'ملفًا غذائيًا مخصصًا، وأهدافًا محسوبة للسعرات والعناصر الغذائية، وخطة وجبات '
        'أسبوعية تُنشأ تلقائيًا وتتكيف معك، وبدائل للمكونات، وتتبعًا للتقدم.',
  ),
  const LegalSection(
    '2. Eligibility and Accounts',
    'You must be at least 16 years old to create a Molokheya account. You create '
        'an account with an email address and password, or by signing in with '
        'Google or Apple. You are responsible for keeping your login credentials '
        'secure and for all activity under your account. Each account is for one '
        'person\'s personal use.\n\n'
        'You can also use Molokheya as a guest without creating an account. Some '
        'features, including Molokheya+, promo codes and the assistant, need an '
        'account. A guest\'s plan is kept only for that guest account on that device '
        'and cannot be recovered after the guest signs out.',
    '٢. الأهلية والحسابات',
    'يجب ألا يقل عمرك عن ١٦ عامًا لإنشاء حساب في ملوخية. يمكنك إنشاء حساب باستخدام '
        'بريد إلكتروني وكلمة مرور، أو بتسجيل الدخول عبر جوجل أو أبل. أنت مسؤول عن '
        'الحفاظ على سرية بيانات دخولك وعن كل نشاط يتم من خلال حسابك. كل حساب مخصص '
        'للاستخدام الشخصي لفرد واحد.\n\n'
        'يمكنك أيضًا استخدام ملوخية كضيف دون إنشاء حساب. وتحتاج بعض المميزات، ومنها '
        'ملوخية+ ورموز العروض والمساعد، إلى حساب. وتُحفظ خطة الضيف لحساب الضيف على '
        'ذلك الجهاز فقط، ولا يمكن استرجاعها بعد أن يخرج الضيف.',
  ),
  const LegalSection(
    '3. Molokheya+ Subscriptions and Billing',
    'Molokheya+ is billed on a recurring monthly or yearly basis through Google '
        'Play or the Apple App Store, at the price shown at the time of purchase. '
        'Subscriptions renew automatically until cancelled; you can cancel anytime '
        'from your Google Play or App Store account settings, and your access '
        'continues until the end of the period you already paid for. Refunds are '
        'handled by Google or Apple under their own refund policies. We do not '
        'process payments or refunds directly and never see your card details.\n\n'
        'New accounts may be offered a one-time, no-payment-required 7-day free '
        'trial of Molokheya+; it does not auto-convert into a paid subscription and '
        'simply ends after 7 days. Promotional codes, where offered, grant a fixed '
        'number of days of Molokheya+ access to the redeeming account and cannot be '
        'resold, transferred, or exchanged for cash.',
    '٣. اشتراكات ملوخية+ والدفع',
    'تتم فوترة ملوخية+ بشكل متكرر شهريًا أو سنويًا من خلال جوجل بلاي أو متجر تطبيقات '
        'أبل، بالسعر المعروض وقت الشراء. تتجدد الاشتراكات تلقائيًا حتى إلغائها، '
        'ويمكنك الإلغاء في أي وقت من إعدادات حسابك في جوجل بلاي أو متجر أبل، ويستمر '
        'وصولك حتى نهاية المدة التي دفعت ثمنها بالفعل. تتم معالجة المبالغ المستردة '
        'عن طريق جوجل أو أبل وفقًا لسياسات الاسترداد الخاصة بهما. نحن لا نعالج '
        'المدفوعات أو المبالغ المستردة مباشرةً ولا نطلع أبدًا على بيانات بطاقتك.\n\n'
        'قد يُعرض على الحسابات الجديدة تجربة مجانية لمدة ٧ أيام لملوخية+، لمرة واحدة '
        'ودون الحاجة إلى دفع؛ وهي لا تتحول تلقائيًا إلى اشتراك مدفوع بل تنتهي ببساطة '
        'بعد ٧ أيام. أما الأكواد الترويجية، حيثما تُتاح، فتمنح الحساب الذي يستخدمها '
        'عددًا محددًا من أيام ملوخية+، ولا يجوز إعادة بيعها أو نقلها أو استبدالها '
        'بمقابل نقدي.',
  ),
  const LegalSection(
    '4. Not Medical or Dietary Advice',
    'Molokheya provides general nutrition estimates, meal suggestions, and '
        'planning tools for everyday convenience. It is not medical advice, dietary '
        'advice from a licensed professional, or a treatment for any condition. '
        'Calorie and macro targets are calculated from formulas you provide inputs '
        'for (age, weight, height, activity level, goals) and are estimates, not '
        'prescriptions. If you have a medical condition, are pregnant or nursing, or '
        'have specific dietary needs, consult a doctor or registered dietitian '
        'before relying on any plan or target the app produces.\n\n'
        'If you use the app\'s allergy or dietary-restriction filters, understand '
        'that they work from the ingredient tags in our recipe catalog and the '
        'preferences you enter. They are a planning convenience, not a guarantee. '
        'They can be wrong if a recipe is tagged incorrectly or if you have an '
        'allergy or intolerance not covered by the app\'s categories. If you or '
        'anyone you cook for has a severe or life-threatening allergy, you must '
        'independently check every ingredient yourself before eating. Never rely '
        'on this app as your only safeguard.',
    '٤. ليست استشارة طبية أو غذائية',
    'يقدم ملوخية تقديرات غذائية عامة واقتراحات للوجبات وأدوات للتخطيط تيسيرًا '
        'للاستخدام اليومي. وهو ليس استشارة طبية، ولا استشارة غذائية من مختص مرخّص، '
        'ولا علاجًا لأي حالة. تُحسب أهداف السعرات والعناصر الغذائية من معادلات تُدخل '
        'أنت بياناتها (العمر والوزن والطول ومستوى النشاط والأهداف)، وهي تقديرات وليست '
        'وصفات علاجية. إذا كنت تعاني من حالة طبية، أو كنتِ حاملًا أو مرضعة، أو كانت '
        'لديك احتياجات غذائية خاصة، فاستشر طبيبًا أو أخصائي تغذية مسجلًا قبل الاعتماد '
        'على أي خطة أو هدف ينتجه التطبيق.\n\n'
        'إذا استخدمت مرشحات الحساسية أو القيود الغذائية في التطبيق، فاعلم أنها تعمل '
        'اعتمادًا على وسوم المكونات في كتالوج الوصفات لدينا وعلى التفضيلات التي '
        'تدخلها. وهي وسيلة تيسير للتخطيط وليست ضمانًا. وقد تكون غير دقيقة إذا وُسمت '
        'وصفة بشكل خاطئ، أو إذا كانت لديك حساسية أو عدم تحمّل لا تغطيه فئات التطبيق. '
        'إذا كنت أنت أو أي شخص تطهو له مصابًا بحساسية شديدة أو مهددة للحياة، فيجب '
        'عليك التحقق بنفسك من كل مكون قبل تناول الطعام. لا تعتمد أبدًا على هذا '
        'التطبيق بوصفه وسيلة الحماية الوحيدة لديك.',
  ),
  const LegalSection(
    '5. Your Content and Data',
    'You are responsible for the accuracy of the information you enter (profile '
        'details, weight log entries, preferences). We use it only to power the '
        'features you\'ve chosen to use, as described in our Privacy Policy.',
    '٥. المحتوى والبيانات الخاصة بك',
    'أنت مسؤول عن دقة المعلومات التي تدخلها (بيانات الملف الشخصي، وسجلات الوزن، '
        'والتفضيلات). ونحن نستخدمها فقط لتشغيل المميزات التي اخترت استخدامها، على '
        'النحو الموضح في سياسة الخصوصية.',
  ),
  const LegalSection(
    '6. Acceptable Use',
    'You agree not to: use the app for any unlawful purpose; attempt to gain '
        'unauthorized access to other users\' accounts or data; reverse-engineer, '
        'scrape, or bulk-extract the recipe catalog or app code; impersonate '
        'another person; or interfere with the app\'s normal operation.',
    '٦. الاستخدام المقبول',
    'أنت توافق على ألا: تستخدم التطبيق لأي غرض غير قانوني؛ أو تحاول الوصول دون '
        'تصريح إلى حسابات أو بيانات مستخدمين آخرين؛ أو تعكس هندسة كتالوج الوصفات أو '
        'كود التطبيق أو تكشطه أو تستخرجه بالجملة؛ أو تنتحل شخصية شخص آخر؛ أو تتدخل '
        'في التشغيل الطبيعي للتطبيق.',
  ),
  const LegalSection(
    '7. Intellectual Property',
    'The Molokheya name, logo, app design, and original illustrations belong to '
        'us. Recipe content is either originally written for this app or based on '
        'traditional, widely-known preparations; we do not claim ownership over the '
        'underlying traditional dishes themselves. We grant you a limited, '
        'non-exclusive, non-transferable license to use the app for your own '
        'personal, non-commercial meal planning. Nothing here transfers ownership '
        'of the app or its content to you.',
    '٧. الملكية الفكرية',
    'اسم ملوخية وشعاره وتصميم التطبيق والرسوم الأصلية ملك لنا. أما محتوى الوصفات '
        'فهو إما مكتوب أصلًا لهذا التطبيق أو مبني على تحضيرات تقليدية معروفة على نطاق '
        'واسع؛ ونحن لا ندعي ملكية الأطباق التقليدية نفسها. نمنحك ترخيصًا محدودًا وغير '
        'حصري وغير قابل للنقل لاستخدام التطبيق للتخطيط الشخصي غير التجاري لوجباتك. '
        'ولا ينقل أي مما ورد هنا ملكية التطبيق أو محتواه إليك.',
  ),
  const LegalSection(
    '8. Third-Party Services',
    'The app relies on Firebase (a Google service) to store your account data, '
        'and on Google Sign-In, Sign in with Apple, Google Play, and the Apple App '
        'Store for authentication and payment. Your use of those services is also '
        'governed by their own terms and privacy policies. The in-app assistant is '
        'powered by a third-party AI service. Its answers are generated '
        'automatically, may be inaccurate or incomplete, and are not medical, '
        'nutritional or dietary advice. Check recipes and ingredients yourself, '
        'especially if you have allergies.',
    '٨. خدمات الأطراف الثالثة',
    'يعتمد التطبيق على Firebase (وهي خدمة من جوجل) لتخزين بيانات حسابك، وعلى تسجيل '
        'الدخول بجوجل، وتسجيل الدخول بأبل، وجوجل بلاي، ومتجر تطبيقات أبل للمصادقة '
        'والدفع. ويخضع استخدامك لتلك الخدمات أيضًا لشروطها وسياسات الخصوصية الخاصة بها. '
        'ويعمل المساعد داخل التطبيق بخدمة ذكاء اصطناعي من طرف ثالث. وتُولَّد إجاباته '
        'تلقائيًا، وقد تكون غير دقيقة أو غير مكتملة، وليست نصيحة طبية أو غذائية. '
        'تحقق بنفسك من الوصفات والمكونات، خاصة إذا كانت لديك حساسية.',
  ),
  const LegalSection(
    '9. Termination',
    'You may stop using the app and request deletion of your account at any time '
        '(see our Privacy Policy for how). We may suspend or terminate an account '
        'that violates these Terms.',
    '٩. إنهاء الخدمة',
    'يمكنك التوقف عن استخدام التطبيق وطلب حذف حسابك في أي وقت (راجع سياسة الخصوصية '
        'لمعرفة الطريقة). ويجوز لنا تعليق أو إنهاء أي حساب يخالف هذه الشروط.',
  ),
  const LegalSection(
    '10. Disclaimers and Limitation of Liability',
    'The app is provided "as is," without warranties of any kind, express or '
        'implied, including as to the accuracy or completeness of nutrition data, '
        'recipes, or generated plans. To the fullest extent permitted by law, we are '
        'not liable for any indirect, incidental, or consequential damages arising '
        'from your use of the app, including any health-related outcome. Nothing in '
        'these Terms limits liability that cannot be limited under applicable law.',
    '١٠. إخلاء المسؤولية وحدودها',
    'يُقدَّم التطبيق "كما هو"، دون أي ضمانات من أي نوع، صريحة كانت أم ضمنية، بما في '
        'ذلك ما يتعلق بدقة أو اكتمال البيانات الغذائية أو الوصفات أو الخطط المُنشأة. '
        'وإلى أقصى حد يسمح به القانون، لا نتحمل المسؤولية عن أي أضرار غير مباشرة أو '
        'عرضية أو تبعية تنشأ عن استخدامك للتطبيق، بما في ذلك أي نتيجة متعلقة بالصحة. '
        'ولا يحد أي مما ورد في هذه الشروط من مسؤولية لا يمكن الحد منها بموجب القانون '
        'الواجب التطبيق.',
  ),
  const LegalSection(
    '11. Governing Law',
    'These Terms are governed by the laws of the Arab Republic of Egypt, without '
        'regard to conflict-of-law principles.',
    '١١. القانون الواجب التطبيق',
    'تخضع هذه الشروط لقوانين جمهورية مصر العربية، دون اعتبار لمبادئ تنازع القوانين.',
  ),
  const LegalSection(
    '12. Changes to These Terms',
    'We may update these Terms from time to time. If we make material changes, '
        'we\'ll update the "Last updated" date above; continuing to use the app '
        'after a change means you accept the updated Terms.',
    '١٢. التغييرات على هذه الشروط',
    'قد نحدّث هذه الشروط من وقت لآخر. وإذا أجرينا تغييرات جوهرية فسنحدّث تاريخ "آخر '
        'تحديث" أعلاه؛ واستمرارك في استخدام التطبيق بعد التغيير يعني قبولك للشروط '
        'المحدّثة.',
  ),
  const LegalSection(
    '13. Contact',
    'Questions about these Terms? Use the contact button below.',
    '١٣. التواصل',
    'هل لديك أسئلة حول هذه الشروط؟ استخدم زر التواصل بالأسفل.',
  ),
];

String privacyPolicyIntro(String languageCode) => languageCode == 'ar'
    ? 'توضح سياسة الخصوصية هذه ما تجمعه ملوخية من معلومات، ولماذا، وكيف يتم '
        'التعامل معها. ملوخية مبني على Firebase؛ ونحن لا نستخدم شبكات إعلانية ولا '
        'نبيع بياناتك أبدًا. وكي نفهم أي أجزاء التطبيق يستخدمها الناس وأين يتعثرون، '
        'نستخدم Google Analytics for Firebase لعدّ أحداث الاستخدام، على النحو الموضح '
        'أدناه. وإذا اخترت استخدام المساعد الاختياري داخل التطبيق، فإن رسائلك تُعالَج '
        'عبر Cloudflare وAnthropic على النحو الموضح أدناه.'
    : 'This Privacy Policy explains what information Molokheya collects, why, and '
        'how it\'s handled. Molokheya is built on Firebase. We don\'t use advertising '
        'networks and we never sell your data. To understand which parts of the app '
        'people use and where they get stuck, we use Google Analytics for Firebase to '
        'count usage events, as described below. If you choose to use the optional '
        'in-app assistant, your messages are processed by Cloudflare and Anthropic as '
        'described below.';

final List<LegalSection> privacyPolicySections = [
  const LegalSection(
    '1. Information We Collect',
    'Account information: your email address and, if you sign in with Google or '
        'Apple, the name and email associated with that account. We use Firebase '
        'Authentication to manage sign-in. We never see or store your password '
        'directly.\n\n'
        'Consent records: whether you accepted the Terms and Privacy Policy at '
        'sign-up, the date you did, and whether you opted in to receive email '
        'about new recipes and features.\n\n'
        'Nutrition profile data (only if you create one, a Molokheya+ feature): '
        'age, sex, height, weight, activity level, and goal; allergies and '
        'intolerances; dietary and religious preferences; and any ingredients you '
        'mark as excluded or disliked. This is health-adjacent information you '
        'choose to provide so the app can calculate targets and build a plan around '
        'it. We treat it as sensitive and never sell it. It is not shared with anyone, '
        'except in the one case described under "Assistant messages" below.\n\n'
        'Progress data (Molokheya+): weight entries you log over time.\n\n'
        'Plan and shopping data: your weekly meal plan, shopping list, and '
        'favorited recipes.\n\n'
        'Subscription records: your plan, product, expiry, renewal and verification '
        'status. To verify purchases and prevent duplicate claims, our server processes'
        ' purchase tokens or receipts, transaction identifiers and an opaque account '
        'identifier with Google Play or the App Store. Private verification records and'
        ' one-time trial or promotional claim records are kept for subscription checks '
        'and restore, and are removed as part of account deletion. We never receive or '
        'store your payment card details.\n\n'
        'A short-lived hashed deletion marker prevents in-flight requests from '
        'recreating erased records; it is eligible for automatic deletion after one day.\n\n'
        'Assistant messages (only if you use the assistant): the questions you type. '
        'We do not store them on our servers or in your account; they are kept on your '
        'device only while the app is open. To answer, each message is sent to our '
        'assistant service. If you are a Molokheya+ member, it is sent together with '
        'your current week\'s meal plan (meal names and portions) and your daily '
        'calorie and nutrition targets, so the assistant can answer questions about '
        'them. We never send your name, email address, age, sex, height, weight, '
        'allergies or preferences. To enforce daily message limits we keep one number '
        'per account per day: how many messages were used. '
        'If you report an answer, we receive that answer, the question it replied to '
        'and your note, and keep them until we have reviewed them.\n\n'
        'Usage analytics: we use Google Analytics for Firebase to understand how the '
        'app is used. It records events such as the app being opened, the language you '
        'choose, the screens you visit, when you start creating an account, add a meal '
        'to your plan or open the Molokheya+ screen, and whether a promo code or a '
        'purchase was started or completed. Each event is linked to a random '
        'identifier for your installation of the app, together with basic device and '
        'app information: device model, operating system version, app version, '
        'language and approximate country. We do not put your name, email address, '
        'search text, assistant messages or health information in an event. '
        'Advertising identifiers and ad personalisation are switched off for '
        'analytics.\n\n'
        'Guest use: you can use Molokheya as a guest, without an email address. A '
        'guest account is an anonymous account that keeps only your plan, shopping '
        'list and favourites for that device. Guests cannot use Molokheya+ purchases, '
        'promo codes or the assistant until they create an account. If you create an '
        'account, your guest data is kept and joined to it. If you sign out as a '
        'guest, you can no longer reach that guest data.\n\n'
        'What we don\'t collect: we don\'t track your precise location, access your '
        'contacts, use your camera except when you choose to photograph a meal you '
        'cooked, or use advertising SDKs. We don\'t use the analytics described above '
        'to follow you across other apps and websites.',
    '١. المعلومات التي نجمعها',
    'معلومات الحساب: بريدك الإلكتروني، وإذا سجلت الدخول بجوجل أو أبل فالاسم والبريد '
        'المرتبطان بذلك الحساب. نستخدم Firebase Authentication لإدارة تسجيل الدخول، '
        'ولا نطلع أبدًا على كلمة مرورك ولا نخزّنها مباشرةً.\n\n'
        'سجلات الموافقة: ما إذا كنت قد وافقت على الشروط وسياسة الخصوصية عند إنشاء '
        'الحساب، وتاريخ موافقتك، وما إذا كنت قد اخترت تلقي رسائل بريدية عن وصفات '
        'ومميزات جديدة.\n\n'
        'بيانات الملف الغذائي (فقط إذا أنشأت واحدًا، وهي ميزة في ملوخية+): العمر، '
        'والجنس، والطول، والوزن، ومستوى النشاط، والهدف؛ والحساسيات وحالات عدم '
        'التحمّل؛ والتفضيلات الغذائية والدينية؛ وأي مكونات تحددها كمستبعدة أو غير '
        'مرغوبة. هذه معلومات ذات صلة بالصحة تختار أنت تقديمها كي يتمكن التطبيق من '
        'حساب الأهداف وبناء خطة حولها. ونتعامل معها بوصفها معلومات حساسة، ولا نبيعها '
        'أبدًا، ولا نشاركها مع أي جهة إلا في الحالة الوحيدة الموضحة تحت بند "رسائل '
        'المساعد" أدناه.\n\n'
        'بيانات التقدم (ملوخية+): سجلات الوزن التي تدوّنها مع الوقت.\n\n'
        'بيانات الخطة والتسوق: خطة وجباتك الأسبوعية، وقائمة التسوق، والوصفات '
        'المفضلة لديك.\n\n'
        'سجلات الاشتراك: خطتك، والمنتج، وتاريخ الانتهاء، وحالة التجديد والتحقق. للتحقق '
        'من المشتريات ومنع المطالبات المكررة، يعالج خادمنا رموز الشراء أو الإيصالات، '
        'ومعرّفات المعاملات، ومعرّفًا غير مباشر للحساب مع جوجل بلاي أو متجر أبل. تُحفظ '
        'سجلات التحقق الخاصة وسجلات المطالبة بالتجربة أو العروض لمراجعة الاشتراك '
        'واستعادته، وتُحذف ضمن حذف الحساب. ولا نتلقى أو نخزّن بيانات بطاقة الدفع الخاصة'
        ' بك أبدًا.\n\n'
        'تمنع علامة حذف مؤقتة مشتقة من معرّف الحساب باستخدام التجزئة الطلبات الجارية '
        'من إعادة إنشاء السجلات المحذوفة، وتصبح مؤهلة للحذف التلقائي بعد يوم واحد.\n\n'
        'رسائل المساعد (فقط إذا استخدمت المساعد): الأسئلة التي تكتبها. ولا نخزّنها على '
        'خوادمنا ولا في حسابك؛ بل تبقى على جهازك فقط ما دام التطبيق مفتوحًا. وللإجابة '
        'تُرسَل كل رسالة إلى خدمة المساعد لدينا. وإذا كنت من مشتركي ملوخية+ فإنها '
        'تُرسَل مع خطة وجباتك للأسبوع الحالي (أسماء الوجبات والحصص) وأهدافك اليومية '
        'من السعرات والعناصر الغذائية، كي يتمكن المساعد من الإجابة عن أسئلتك بشأنها. '
        'ولا نرسل أبدًا اسمك أو بريدك الإلكتروني أو عمرك أو جنسك أو طولك أو وزنك أو '
        'حساسياتك أو تفضيلاتك. ولتطبيق الحد اليومي للرسائل نحتفظ برقم واحد لكل حساب '
        'في كل يوم: عدد الرسائل المستخدمة. '
        'وإذا بلّغت عن رد، فإننا نستلم هذا الرد والسؤال الذي كان ردًا عليه وملاحظتك، '
        'ونحتفظ بها إلى أن نراجعها.\n\n'
        'تحليلات الاستخدام: نستخدم Google Analytics for Firebase لنفهم كيف يُستخدم '
        'التطبيق. وهو يسجّل أحداثًا مثل فتح التطبيق، واللغة التي تختارها، والشاشات '
        'التي تزورها، وبدء إنشاء حساب، وإضافة وجبة إلى خطتك، وفتح شاشة ملوخية+، وما '
        'إذا كان رمز العرض أو عملية الشراء قد بدأ أو اكتمل. ويرتبط كل حدث بمعرّف '
        'عشوائي لنسختك من التطبيق، مع معلومات أساسية عن الجهاز والتطبيق: طراز '
        'الجهاز، وإصدار نظام التشغيل، وإصدار التطبيق، واللغة، والدولة التقريبية. '
        'ولا نضع اسمك أو بريدك الإلكتروني أو نص البحث أو رسائل المساعد أو معلوماتك '
        'الصحية في أي حدث. ومعرّفات الإعلانات وتخصيص الإعلانات معطّلة في '
        'التحليلات.\n\n'
        'الاستخدام كضيف: يمكنك استخدام ملوخية كضيف دون بريد إلكتروني. حساب الضيف '
        'حساب مجهول يحفظ فقط خطتك وقائمة تسوقك ووصفاتك المفضلة على ذلك الجهاز. ولا '
        'يستطيع الضيف استخدام اشتراك ملوخية+ أو رموز العروض أو المساعد حتى ينشئ '
        'حسابًا. وإذا أنشأت حسابًا فتُحفظ بيانات الضيف وتُربط به. وإذا خرجت كضيف '
        'فلن تتمكن بعد ذلك من الوصول إلى بيانات الضيف.\n\n'
        'ما لا نجمعه: لا نتتبع موقعك الدقيق، ولا نصل إلى جهات اتصالك، ولا نستخدم '
        'الكاميرا إلا حين تختار تصوير وجبة طبختها، ولا نستخدم أدوات إعلانية. ولا '
        'نستخدم التحليلات الموضحة أعلاه لتتبعك عبر تطبيقات ومواقع أخرى.',
  ),
  const LegalSection(
    '2. How We Use Your Information',
    'To provide the features you use: sign you in, save and sync your plan and '
        'shopping list across your devices, calculate your nutrition targets, '
        'generate and adapt your weekly plan, track your progress, and manage your '
        'Molokheya+ subscription status. We also use your email address to respond '
        'if you contact us for support, and, only if you opted in, to send you '
        'occasional email about new recipes and features. You can withdraw that '
        'permission at any time without affecting your account. If you choose to use '
        'the assistant, we use your messages, and the plan data described above, only '
        'to answer you. We use usage analytics only to understand and improve the '
        'app: which features are used, where people leave, and how well the app '
        'performs.',
    '٢. كيف نستخدم معلوماتك',
    'لتوفير المميزات التي تستخدمها: تسجيل دخولك، وحفظ خطتك وقائمة تسوقك ومزامنتهما '
        'عبر أجهزتك، وحساب أهدافك الغذائية، وإنشاء خطتك الأسبوعية وتكييفها، وتتبع '
        'تقدمك، وإدارة حالة اشتراكك في ملوخية+. كما نستخدم بريدك الإلكتروني للرد '
        'عليك إذا تواصلت معنا للدعم، وكذلك، فقط إذا اخترت ذلك، لإرسال رسائل من وقت '
        'لآخر عن وصفات ومميزات جديدة. ويمكنك سحب هذا الإذن في أي وقت دون أن يؤثر ذلك '
        'على حسابك. وإذا اخترت استخدام المساعد، فإننا نستخدم رسائلك وبيانات الخطة '
        'الموضحة أعلاه فقط للإجابة عنك. ونستخدم تحليلات الاستخدام فقط لفهم التطبيق '
        'وتحسينه: أي المميزات تُستخدم، وأين يغادر الناس، ومدى جودة أداء التطبيق.',
  ),
  const LegalSection(
    '3. Where Your Data Is Stored',
    'Your data is stored in Firebase (Google Cloud), encrypted in transit. '
        'Access is restricted by server-side security rules so that only your own '
        'signed-in account can read or write your data. No other user, and no '
        'public listing, can see it. Firebase\'s infrastructure may process or store '
        'data in Google Cloud regions outside Egypt; by using the app, you consent '
        'to this transfer. If you use the assistant, your messages pass through a '
        'service we run on Cloudflare and are processed by Anthropic. Both may '
        'process data in regions outside Egypt; by using the assistant, you consent '
        'to this transfer.',
    '٣. أين تُخزَّن بياناتك',
    'تُخزَّن بياناتك في Firebase (سحابة جوجل)، ومشفّرة أثناء النقل. والوصول إليها '
        'مقيّد بقواعد أمان على الخادم بحيث لا يستطيع قراءتها أو الكتابة فيها سوى '
        'حسابك أنت بعد تسجيل الدخول. ولا يمكن لأي مستخدم آخر ولا لأي قائمة عامة '
        'الاطلاع عليها. وقد تعالج بنية Firebase التحتية البيانات أو تخزّنها في مناطق '
        'لسحابة جوجل خارج مصر؛ وباستخدامك التطبيق فإنك توافق على هذا النقل. وإذا '
        'استخدمت المساعد، فإن رسائلك تمر عبر خدمة نشغّلها على Cloudflare وتُعالَج لدى '
        'Anthropic. وقد يعالج كلاهما البيانات في مناطق خارج مصر؛ وباستخدامك المساعد '
        'فإنك توافق على هذا النقل.',
  ),
  const LegalSection(
    '4. Who We Share Data With',
    'We do not sell your data, and we do not share it with advertisers. The only '
        'parties involved are the ones needed to run the app itself: Firebase/Google '
        'Cloud (our backend infrastructure and, if used, Google Sign-In), Google '
        '(through Google Analytics for Firebase, which receives the usage events '
        'described above and processes them for us), Sign in '
        'with Apple, and Google Play or the Apple App Store (who process your '
        'Molokheya+ payments and verify purchase and subscription records, never card '
        'details), and, only if you use the optional assistant, Cloudflare (which '
        'runs our assistant service) and Anthropic (the AI service that writes the '
        'replies). Anthropic\'s terms state that it may not train its models on the '
        'content we send it, and Anthropic deletes messages it receives through its '
        'API from its systems within 30 days, except where it must keep them for '
        'legal or safety reasons. We may also disclose information if legally '
        'required to do so.',
    '٤. مع من نشارك البيانات',
    'نحن لا نبيع بياناتك، ولا نشاركها مع المعلنين. والأطراف الوحيدة المعنية هي تلك '
        'اللازمة لتشغيل التطبيق نفسه: Firebase وسحابة جوجل (بنيتنا الخلفية، وتسجيل '
        'الدخول بجوجل إن استُخدم)، وGoogle (عبر Google Analytics for Firebase التي '
        'تتلقى أحداث الاستخدام الموضحة أعلاه وتعالجها لصالحنا)، وتسجيل الدخول بأبل، '
        'وجوجل بلاي أو متجر تطبيقات '
        'أبل (اللذان يعالجان دفعات ملوخية+ ويتحققان من سجلات الشراء والاشتراك، دون '
        'مشاركة بيانات بطاقتك معنا)، وكذلك، فقط إذا استخدمت المساعد الاختياري، '
        'Cloudflare (التي تشغّل خدمة المساعد لدينا) وAnthropic (خدمة الذكاء '
        'الاصطناعي التي تكتب الردود). وتنص شروط Anthropic على أنه لا يجوز لها تدريب '
        'نماذجها على المحتوى الذي نرسله إليها، وهي تحذف الرسائل التي تصلها عبر '
        'واجهتها البرمجية من أنظمتها خلال 30 يومًا، إلا ما يلزمها الاحتفاظ به لأسباب '
        'قانونية أو أمنية. وقد نفصح عن معلومات أيضًا إذا ألزمنا القانون بذلك.',
  ),
  const LegalSection(
    '5. Your Rights',
    'You can access, correct, or export your profile, progress, and plan data '
        'directly in the app at any time. To request deletion of your account and '
        'all associated data, email us using the contact button at the end of '
        'this policy, from the address on your account. We will delete it '
        'within a reasonable time, except where we '
        'must retain limited records to comply with the law. If you are in the '
        'European Economic Area or UK, you have the rights afforded under GDPR; if '
        'you are in Egypt, you have the rights afforded under the Personal Data '
        'Protection Law (Law No. 151 of 2020). Both include the right to access, '
        'correct, and delete your data as described above.',
    '٥. حقوقك',
    'يمكنك الاطلاع على بيانات ملفك وتقدمك وخطتك أو تصحيحها أو تصديرها مباشرةً من '
        'داخل التطبيق في أي وقت. ولطلب حذف حسابك وكل البيانات المرتبطة به، راسلنا '
        'عبر زر التواصل في نهاية هذه السياسة، من البريد المسجّل على حسابك. وسنحذفه خلال مدة معقولة، '
        'باستثناء ما يتعين علينا الاحتفاظ به من سجلات محدودة امتثالًا للقانون. إذا كنت '
        'في المنطقة الاقتصادية الأوروبية أو المملكة المتحدة فلك الحقوق المقررة بموجب '
        'اللائحة العامة لحماية البيانات (GDPR)؛ وإذا كنت في مصر فلك الحقوق المقررة '
        'بموجب قانون حماية البيانات الشخصية (القانون رقم ١٥١ لسنة ٢٠٢٠). وكلاهما '
        'يشمل الحق في الاطلاع على بياناتك وتصحيحها وحذفها على النحو الموضح أعلاه.',
  ),
  const LegalSection(
    '6. Data Retention',
    'We keep your data for as long as your account is active. If you request '
        'deletion, we remove it within a reasonable time, other than the limited '
        'records we\'re required to keep for legal or accounting purposes. We do not '
        'keep your assistant conversations, except a report you choose to send. '
        'The daily message count is a single number '
        'per account that is overwritten the next day. Usage analytics are kept in '
        'Google Analytics for no more than 14 months and then deleted.',
    '٦. الاحتفاظ بالبيانات',
    'نحتفظ ببياناتك ما دام حسابك نشطًا. وإذا طلبت الحذف فإننا نزيلها خلال مدة '
        'معقولة، فيما عدا السجلات المحدودة التي يُطلب منا الاحتفاظ بها لأغراض قانونية '
        'أو محاسبية. ولا نحتفظ بمحادثاتك مع المساعد، إلا بلاغًا تختار أنت إرساله. وعدد الرسائل اليومي رقم واحد '
        'لكل حساب يُستبدل في اليوم التالي. وتُحفظ تحليلات الاستخدام في Google '
        'Analytics مدة لا تزيد على ١٤ شهرًا ثم تُحذف.',
  ),
  const LegalSection(
    '7. Children\'s Privacy',
    'Molokheya is not directed at children under 13, and we do not knowingly '
        'collect information from children under 13. If you believe a child has '
        'provided us with personal information, contact us and we will delete it.',
    '٧. خصوصية الأطفال',
    'ملوخية غير موجّه للأطفال دون سن ١٣ عامًا، ونحن لا نجمع عن علم معلومات من أطفال '
        'دون سن ١٣. وإذا كنت تعتقد أن طفلًا قد زوّدنا بمعلومات شخصية، فتواصل معنا '
        'وسنحذفها.',
  ),
  const LegalSection(
    '8. Health Information Note',
    'Nutrition profile and progress data you enter is used only to power the '
        'app\'s planning and tracking features described above and, if you choose to '
        'use the assistant, the plan and daily targets derived from it are sent to '
        'the assistant as described in section 4. It is not reviewed '
        'by a medical professional, not used for any medical purpose, and not '
        'shared with insurers or employers. See our Terms of Service for the full '
        'nutrition/health disclaimer. The assistant\'s answers are generated by AI, '
        'may be wrong, and are not medical advice.',
    '٨. ملاحظة بشأن المعلومات الصحية',
    'تُستخدم بيانات الملف الغذائي والتقدم التي تدخلها فقط لتشغيل مميزات التخطيط '
        'والتتبع الموضحة أعلاه، وإذا اخترت استخدام المساعد فإن الخطة والأهداف '
        'اليومية المشتقة منها تُرسَل إليه على النحو الموضح في البند ٤. ولا يراجعها '
        'مختص طبي، ولا تُستخدم لأي غرض طبي، ولا '
        'تُشارك مع شركات التأمين أو جهات العمل. راجع شروط الاستخدام للاطلاع على إخلاء '
        'المسؤولية الكامل بشأن التغذية والصحة. وتُولَّد إجابات المساعد بالذكاء '
        'الاصطناعي، وقد تكون خاطئة، وليست نصيحة طبية.',
  ),
  const LegalSection(
    '9. Changes to This Policy',
    'We may update this policy from time to time; if we make material changes, '
        'we\'ll update the "Last updated" date above.',
    '٩. التغييرات على هذه السياسة',
    'قد نحدّث هذه السياسة من وقت لآخر؛ وإذا أجرينا تغييرات جوهرية فسنحدّث تاريخ "آخر '
        'تحديث" أعلاه.',
  ),
  const LegalSection(
    '10. Contact Us',
    'Questions about this policy or your data? Use the contact button below.',
    '١٠. تواصل معنا',
    'هل لديك أسئلة حول هذه السياسة أو بياناتك؟ استخدم زر التواصل بالأسفل.',
  ),
];
