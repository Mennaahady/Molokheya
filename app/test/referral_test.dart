import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/repositories/promo_code_repository.dart';
import 'package:molokheya/data/services/billing_client.dart';
import 'package:molokheya/features/subscription/invite_friends_card.dart';
import 'package:molokheya/l10n/app_localizations.dart';

class _Billing extends Fake implements BillingClient {
  _Billing(this.response);
  final Map<String, dynamic> response;
  String? lastAction;
  @override
  Future<Map<String, dynamic>> call(
    String action, [
    Map<String, dynamic> values = const {},
    String? idToken,
  ]) async {
    lastAction = action;
    return response;
  }
}

Widget _app(
  Locale locale,
  Widget home, {
  List<Override> overrides = const [],
}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: home)),
      ),
    );

void main() {
  test('the invite code and its count come from the billing server', () async {
    final billing = _Billing({
      'code': 'K7MQ2XA',
      'count': 2,
      'max': 5,
      'days': 30,
    });
    final info = await ReferralRepository(billing).myCode();
    expect(billing.lastAction, 'referralCode');
    expect([info.code, info.count, info.max, info.days], ['K7MQ2XA', 2, 5, 30]);
  });

  test('a reply with no code is an error, not an empty card', () async {
    await expectLater(
      ReferralRepository(_Billing({'result': 'x'})).myCode(),
      throwsA(isA<BillingClientException>()),
    );
  });

  test('the new refusals are told apart from a wrong code', () async {
    for (final entry in {
      'notEligible': PromoCodeRedemptionResult.notEligible,
      'referralOwn': PromoCodeRedemptionResult.referralOwn,
    }.entries) {
      final r = await PromoCodeRepository(_Billing({'result': entry.key}))
          .redeem('K7MQ2XA', 'uid');
      expect(r.result, entry.value);
    }
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets(
      'the invite card shows the code, the count and both buttons (${locale.languageCode})',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _app(
            locale,
            const InviteFriendsCard(),
            overrides: [
              referralInfoProvider.overrideWith(
                (ref) async => const ReferralInfo(
                  code: 'K7MQ2XA',
                  count: 2,
                  max: 5,
                  days: 30,
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('K7MQ2XA'), findsOneWidget);
        expect(find.byIcon(Icons.share_outlined), findsOneWidget);
        expect(find.byIcon(Icons.copy_outlined), findsOneWidget);
      },
    );
  }

  testWidgets('if the code cannot be loaded the card is simply not there',
      (tester) async {
    await tester.pumpWidget(
      _app(
        const Locale('en'),
        const InviteFriendsCard(),
        overrides: [
          referralInfoProvider.overrideWith(
            (ref) async =>
                throw const BillingClientException('billing_unavailable'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNothing);
    expect(find.text('Retry'), findsNothing);
    expect(find.byIcon(Icons.share_outlined), findsNothing);
  });
}
