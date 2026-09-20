import 'legal_document_screen.dart';

/// The contact address for legal and privacy requests.
///
/// TEMPORARY. This is Menna's personal inbox, used because the previous
/// value, support@molokheya-app.com, cannot receive mail: that domain is
/// suspended on a registrant-contact hold, so it has no MX record. A legal
/// document whose deletion route goes nowhere is not a usable one, and
/// under GDPR and Egypt's PDPL that route has to work.
///
/// Replace with the app's own address as soon as one exists. It must NOT be
/// a personal address on the Play listing, which Google displays publicly.
const String legalContactEmail = 'mennaadel62@gmail.com';

const String legalLastUpdated = 'Last updated: July 25, 2026';

const String termsOfServiceIntro =
    'These Terms of Service ("Terms") govern your use of Molokheya, an Egyptian '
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
  ),
  const LegalSection(
    '2. Eligibility and Accounts',
    'You must be at least 16 years old to create a Molokheya account. You create '
        'an account with an email address and password, or by signing in with '
        'Google. You are responsible for keeping your login credentials secure and '
        'for all activity under your account. Each account is for one person\'s '
        'personal use.',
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
  ),
  const LegalSection(
    '5. Your Content and Data',
    'You are responsible for the accuracy of the information you enter (profile '
        'details, weight log entries, preferences). We use it only to power the '
        'features you\'ve chosen to use, as described in our Privacy Policy.',
  ),
  const LegalSection(
    '6. Acceptable Use',
    'You agree not to: use the app for any unlawful purpose; attempt to gain '
        'unauthorized access to other users\' accounts or data; reverse-engineer, '
        'scrape, or bulk-extract the recipe catalog or app code; impersonate '
        'another person; or interfere with the app\'s normal operation.',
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
  ),
  const LegalSection(
    '8. Third-Party Services',
    'The app relies on Firebase (a Google service) to store your account data, '
        'and on Google Sign-In, Google Play, and the Apple App Store for '
        'authentication and payment. Your use of those services is also governed by '
        'their own terms and privacy policies.',
  ),
  const LegalSection(
    '9. Termination',
    'You may stop using the app and request deletion of your account at any time '
        '(see our Privacy Policy for how). We may suspend or terminate an account '
        'that violates these Terms.',
  ),
  const LegalSection(
    '10. Disclaimers and Limitation of Liability',
    'The app is provided "as is," without warranties of any kind, express or '
        'implied, including as to the accuracy or completeness of nutrition data, '
        'recipes, or generated plans. To the fullest extent permitted by law, we are '
        'not liable for any indirect, incidental, or consequential damages arising '
        'from your use of the app, including any health-related outcome. Nothing in '
        'these Terms limits liability that cannot be limited under applicable law.',
  ),
  const LegalSection(
    '11. Governing Law',
    'These Terms are governed by the laws of the Arab Republic of Egypt, without '
        'regard to conflict-of-law principles.',
  ),
  const LegalSection(
    '12. Changes to These Terms',
    'We may update these Terms from time to time. If we make material changes, '
        'we\'ll update the "Last updated" date above; continuing to use the app '
        'after a change means you accept the updated Terms.',
  ),
  const LegalSection('13. Contact', 'Questions about these Terms? Contact us at $legalContactEmail.'),
];

const String privacyPolicyIntro =
    'This Privacy Policy explains what information Molokheya collects, why, and '
    'how it\'s handled. Molokheya is built on Firebase; we don\'t use advertising '
    'networks or third-party analytics, and we never sell your data.';

final List<LegalSection> privacyPolicySections = [
  const LegalSection(
    '1. Information We Collect',
    'Account information: your email address and, if you sign in with Google, '
        'the name and email associated with that Google account. We use Firebase '
        'Authentication to manage sign-in. We never see or store your password '
        'directly.\n\n'
        'Nutrition profile data (only if you create one, a Molokheya+ feature): '
        'age, sex, height, weight, activity level, and goal; allergies and '
        'intolerances; dietary and religious preferences; and any ingredients you '
        'mark as excluded or disliked. This is health-adjacent information you '
        'choose to provide so the app can calculate targets and build a plan around '
        'it. We treat it as sensitive, and it is never shared or sold.\n\n'
        'Progress data (Molokheya+): weight entries you log over time.\n\n'
        'Plan and shopping data: your weekly meal plan, shopping list, and '
        'favorited recipes.\n\n'
        'Subscription status: whether your account is on the free plan or '
        'Molokheya+, and its renewal date, supplied to us by Google Play or the '
        'App Store. We never receive or store your payment card details; those stay '
        'with Google or Apple entirely.\n\n'
        'What we don\'t collect: we don\'t track your precise location, access your '
        'contacts or camera, or use any advertising or analytics SDK to track your '
        'behavior in the app or across other apps and websites.',
  ),
  const LegalSection(
    '2. How We Use Your Information',
    'To provide the features you use: sign you in, save and sync your plan and '
        'shopping list across your devices, calculate your nutrition targets, '
        'generate and adapt your weekly plan, track your progress, and manage your '
        'Molokheya+ subscription status. We also use your email address to respond '
        'if you contact us for support.',
  ),
  const LegalSection(
    '3. Where Your Data Is Stored',
    'Your data is stored in Firebase (Google Cloud), encrypted in transit. '
        'Access is restricted by server-side security rules so that only your own '
        'signed-in account can read or write your data. No other user, and no '
        'public listing, can see it. Firebase\'s infrastructure may process or store '
        'data in Google Cloud regions outside Egypt; by using the app, you consent '
        'to this transfer.',
  ),
  const LegalSection(
    '4. Who We Share Data With',
    'We do not sell your data, and we do not share it with advertisers. The only '
        'parties involved are the ones needed to run the app itself: Firebase/Google '
        'Cloud (our backend infrastructure and, if used, Google Sign-In), and Google '
        'Play or the Apple App Store (who process your Molokheya+ payment and tell '
        'us only your subscription status, never your payment details). We may also '
        'disclose information if legally required to do so.',
  ),
  const LegalSection(
    '5. Your Rights',
    'You can access, correct, or export your profile, progress, and plan data '
        'directly in the app at any time. To request deletion of your account and '
        'all associated data, email us at $legalContactEmail from the address on '
        'your account. We will delete it within a reasonable time, except where we '
        'must retain limited records to comply with the law. If you are in the '
        'European Economic Area or UK, you have the rights afforded under GDPR; if '
        'you are in Egypt, you have the rights afforded under the Personal Data '
        'Protection Law (Law No. 151 of 2020). Both include the right to access, '
        'correct, and delete your data as described above.',
  ),
  const LegalSection(
    '6. Data Retention',
    'We keep your data for as long as your account is active. If you request '
        'deletion, we remove it within a reasonable time, other than the limited '
        'records we\'re required to keep for legal or accounting purposes.',
  ),
  const LegalSection(
    '7. Children\'s Privacy',
    'Molokheya is not directed at children under 13, and we do not knowingly '
        'collect information from children under 13. If you believe a child has '
        'provided us with personal information, contact us and we will delete it.',
  ),
  const LegalSection(
    '8. Health Information Note',
    'Nutrition profile and progress data you enter is used only to power the '
        'app\'s planning and tracking features described above. It is not reviewed '
        'by a medical professional, not used for any medical purpose, and not '
        'shared with insurers or employers. See our Terms of Service for the full '
        'nutrition/health disclaimer.',
  ),
  const LegalSection(
    '9. Changes to This Policy',
    'We may update this policy from time to time; if we make material changes, '
        'we\'ll update the "Last updated" date above.',
  ),
  const LegalSection('10. Contact Us', 'Questions about this policy or your data? Contact us at $legalContactEmail.'),
];
