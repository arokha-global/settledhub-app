import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../data/models/local_store.dart';
import '../../data/repositories/local_stores_repository.dart';

/// Claim a store offer (website: /local-stores/:slug/claim/:code). Shows the QR
/// the website shows; scanning it opens the website's claim-card download.
class StoreClaimPage extends StatefulWidget {
  const StoreClaimPage({super.key, required this.slug, required this.code, this.preview, this.repository});

  final String slug;
  final String code;
  final (LocalStore?, StorePromotion)? preview;
  final LocalStoresRepository? repository;

  /// The URL the website's QR encodes.
  static String claimUrl(String slug, String code) =>
      '${AppConfig.websiteUrl}/claim/${Uri.encodeComponent(slug)}/${Uri.encodeComponent(code)}';

  @override
  State<StoreClaimPage> createState() => _StoreClaimPageState();
}

class _StoreClaimPageState extends State<StoreClaimPage> {
  late final LocalStoresRepository _repo = widget.repository ?? LocalStoresRepository();
  LocalStore? _store;
  StorePromotion? _promo;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _store = widget.preview?.$1;
    _promo = widget.preview?.$2;
    if (_store != null && _promo != null) {
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final store = await _repo.bySlug(widget.slug);
      final code = widget.code.toUpperCase();
      final promo = store.promotions.where((p) => p.code == code).firstOrNull;
      if (!mounted) return;
      setState(() {
        _store = store;
        _promo = promo;
        if (promo == null) _error = 'This offer no longer exists or the link is invalid.';
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final promo = _promo;
    if (store == null || promo == null) {
      return DetailLoadingScaffold(
        loading: _loading,
        error: _error,
        onRetry: _load,
        notFound: 'This offer no longer exists or the link is invalid.',
      );
    }
    final theme = Theme.of(context);
    final url = StoreClaimPage.claimUrl(widget.slug, promo.code);
    return Scaffold(
      appBar: AppBar(title: const Text('Claim Offer')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            store.name.toUpperCase(),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(color: context.colors.primary, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Center(child: Chip(label: Text('${promo.discount} off · ${promo.title}'))),
          const SizedBox(height: 16),
          Center(
            child: Semantics(
              label: 'QR code for promo code ${promo.code}',
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: context.colors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(
                  data: url,
                  size: 232,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF0F172A)),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('SCAN TO VERIFY', textAlign: TextAlign.center, style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(
            'Present this QR code to the store staff to claim your exclusive discount. Scanning downloads a '
            'SettledHub-branded claim card with your code, expiry and terms.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => openExternal(context, Uri.parse(url)),
            icon: const Icon(Icons.download_outlined),
            label: const Text('Download claim card'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _row(theme, 'Promo code', promo.code, mono: true),
                  _row(theme, 'Expires', promo.expiry == null ? '—' : Formatters.date(promo.expiry)),
                  if (promo.terms != null) _row(theme, 'Terms', promo.terms!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(ThemeData theme, String label, String value, {bool mono = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFamily: mono ? 'monospace' : null,
            ),
          ),
        ),
      ],
    ),
  );
}
