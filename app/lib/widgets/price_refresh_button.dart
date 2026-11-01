import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/brand_price_repository.dart';
import '../data/services/brand_price_sync.dart';
import '../l10n/app_localizations.dart';

class PriceRefreshButton extends ConsumerStatefulWidget {
  const PriceRefreshButton({super.key});
  @override
  ConsumerState<PriceRefreshButton> createState() => _PriceRefreshButtonState();
}

class _PriceRefreshButtonState extends ConsumerState<PriceRefreshButton> {
  bool _busy = false;
  PriceRefreshResult? _result;
  Future<void> _refresh() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await ref.read(brandPriceSyncProvider).refresh();
    if (!mounted) return;
    if (result == PriceRefreshResult.updated) {
      ref.invalidate(brandPriceCatalogProvider);
    }
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = switch (_result) {
      PriceRefreshResult.updated => l10n.priceRefreshUpdated,
      PriceRefreshResult.unchanged => l10n.priceRefreshUnchanged,
      PriceRefreshResult.unavailable => l10n.priceRefreshUnavailable,
      PriceRefreshResult.failed => l10n.priceRefreshFailed,
      null => null,
    };
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: _busy ? null : _refresh,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
              label: Text(_busy ? l10n.priceRefreshing : l10n.priceRefresh),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
                child: Semantics(
                    liveRegion: true,
                    child: Text(message,
                        style: Theme.of(context).textTheme.bodySmall)),
              ),
          ]),
    );
  }
}
