import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/budget/weekly_plan_cost_calculator.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/molokheya_logo.dart';

/// A picture of the person's week, made to be posted: each planned day with its
/// dishes, the estimated cost of the week, and the app's name. Prices are the
/// app's own estimates and the card says so. No link is drawn on it (the link
/// goes in the message that carries it).
///
/// Fixed 4:5 shape, so it looks the same in a WhatsApp chat, a story and a feed.
class WeekShareCard extends StatelessWidget {
  final WeeklyPlan plan;
  final Map<String, Meal> mealsById;

  const WeekShareCard({super.key, required this.plan, required this.mealsById});

  static const double width = 360;
  static const double height = 450;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cost = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);
    final rows = <Widget>[];
    for (final day in weekDayOrder) {
      final names = [
        for (final id in plan.days[day] ?? const <String>[])
          if (mealsById[id] != null)
            isArabic ? mealsById[id]!.nameAr : mealsById[id]!.nameEn,
      ];
      if (names.isEmpty) continue;
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  labelForDay(l10n, day),
                  style: const TextStyle(
                    color: AppTheme.greenText,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  names.join(isArabic ? '، ' : ', '),
                  style: const TextStyle(
                      color: AppTheme.darkColor, fontSize: 15, height: 1.25),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(color: AppTheme.surfaceLight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppTheme.primaryGreen,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: Row(
              children: [
                const MolokheyaLogo(size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.shareWeekTitle,
                    style: const TextStyle(
                      color: AppTheme.cream,
                      fontWeight: FontWeight.w700,
                      fontSize: 21,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              // A busy week scales down to fit instead of overflowing the fixed card.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.topStart,
                child: SizedBox(
                  width: width - 40,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: rows,
                  ),
                ),
              ),
            ),
          ),
          if (!cost.isEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: AppTheme.accentGold.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.shareWeekTotal(formatCostEgp(l10n, cost.totalEgp)),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.darkColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Text(
              l10n.shareWeekFooter,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.greenText, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows the card and a Share button. The picture is taken from the card that is
/// on screen, so what is shared is exactly what was seen.
Future<void> showShareWeekDialog(
  BuildContext context, {
  required WeeklyPlan plan,
  required Map<String, Meal> mealsById,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ShareWeekDialog(plan: plan, mealsById: mealsById),
  );
}

class _ShareWeekDialog extends StatefulWidget {
  final WeeklyPlan plan;
  final Map<String, Meal> mealsById;
  const _ShareWeekDialog({required this.plan, required this.mealsById});

  @override
  State<_ShareWeekDialog> createState() => _ShareWeekDialogState();
}

class _ShareWeekDialogState extends State<_ShareWeekDialog> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share(AppLocalizations l10n) async {
    setState(() => _busy = true);
    try {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'image/png')],
          fileNameOverrides: const ['molokheya-week.png'],
          text: l10n.shareWeekMessage,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.shareWeekError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              child: RepaintBoundary(
                key: _key,
                child: Directionality(
                  textDirection: Directionality.of(context),
                  child: WeekShareCard(
                      plan: widget.plan, mealsById: widget.mealsById),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.ios_share),
              label: Text(l10n.shareWeekCta),
              onPressed: _busy ? null : () => _share(l10n),
            ),
          ],
        ),
      ),
    );
  }
}
