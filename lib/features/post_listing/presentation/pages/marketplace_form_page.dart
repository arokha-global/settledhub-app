import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/widgets/detail_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../marketplace/data/models/marketplace_item.dart';
import '../../data/models/listing_drafts.dart';
import '../../data/models/marketplace_subcategories.dart';
import '../cubit/listing_form_cubits.dart';
import '../widgets/form_widgets.dart';

/// Post or edit a marketplace item (website: /dashboard/marketplace/new and listings/:id/edit).
class MarketplaceFormPage extends StatelessWidget {
  const MarketplaceFormPage({super.key, this.editId, this.cubit});

  final String? editId;
  final MarketplaceFormCubit? cubit;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthBloc>().state;
    final name = auth is AuthAuthenticated ? auth.user.firstName : null;
    return BlocProvider(
      create: (_) => (cubit ?? MarketplaceFormCubit(editId: editId, name: name))..loadForEdit(),
      child: _MarketplaceForm(editing: editId != null),
    );
  }
}

class _MarketplaceForm extends StatelessWidget {
  const _MarketplaceForm({required this.editing});
  final bool editing;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MarketplaceFormCubit, MarketplaceFormState>(
      listenWhen: (a, b) =>
          !a.status.done && b.status.done ||
          a.status.submitError != b.status.submitError ||
          a.errors.isEmpty && b.errors.isNotEmpty,
      listener: (context, s) {
        final m = ScaffoldMessenger.of(context);
        if (s.status.done) {
          m.showSnackBar(SnackBar(content: Text(editing ? 'Item updated.' : 'Marketplace item submitted for review.')));
          Navigator.of(context).pop(true);
        } else if (s.status.submitError != null) {
          m.showSnackBar(SnackBar(content: Text(s.status.submitError!)));
        } else if (s.errors.isNotEmpty) {
          m.showSnackBar(SnackBar(content: Text(s.errors.values.first)));
        }
      },
      builder: (context, s) {
        final c = context.read<MarketplaceFormCubit>();
        if (s.status.loading || s.status.loadError != null) {
          return DetailLoadingScaffold(
            loading: s.status.loading,
            error: s.status.loadError,
            onRetry: c.loadForEdit,
            notFound: 'Item not found',
          );
        }
        final d = s.draft;
        final e = s.errors;
        final busy = s.status.submitting;
        final subs = kMarketplaceSubcategories[d.category] ?? const [];
        final textTheme = Theme.of(context).textTheme;
        return PopScope(
          canPop: !busy,
          child: Scaffold(
            appBar: AppBar(title: Text(editing ? 'Edit item' : 'Sell an Item')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Semantics(header: true, child: Text('Item Details', style: textTheme.titleLarge)),
                const SizedBox(height: 16),
                DraftField(
                  label: 'Item Title',
                  hint: 'e.g., MacBook Pro 2024 M3',
                  value: d.title,
                  error: e['title'],
                  caps: TextCapitalization.sentences,
                  onChanged: (v) => c.update((x) => x.copyWith(title: v), 'title'),
                ),
                OptionDropdown(
                  label: 'Category',
                  hint: 'Select category',
                  options: kMarketplaceCategories.entries.map((x) => (x.key, x.value)).toList(),
                  value: d.category,
                  error: e['category'],
                  onChanged: c.setCategory,
                ),
                if (subs.isNotEmpty)
                  OptionDropdown(
                    label: 'Subcategory',
                    hint: 'Select subcategory (optional)',
                    options: subs,
                    value: d.subcategory,
                    allowNone: true,
                    onChanged: (v) => c.update((x) => x.copyWith(subcategory: v)),
                  ),
                DraftField(
                  label: 'Price (£)',
                  hint: '0',
                  value: d.price,
                  error: e['price'],
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  onChanged: (v) => c.update((x) => x.copyWith(price: v), 'price'),
                ),
                OptionDropdown(
                  label: 'Condition',
                  hint: 'Select condition',
                  options: kConditions,
                  value: d.condition,
                  onChanged: (v) => c.update((x) => x.copyWith(condition: v)),
                ),
                DraftField(
                  label: 'City / Town',
                  hint: 'e.g., Watford, Birmingham',
                  value: d.city,
                  caps: TextCapitalization.words,
                  onChanged: (v) => c.update((x) => x.copyWith(city: v)),
                ),
                DraftField(
                  label: 'State / Region / County',
                  hint: 'e.g., Hertfordshire, West Midlands',
                  value: d.region,
                  caps: TextCapitalization.words,
                  onChanged: (v) => c.update((x) => x.copyWith(region: v)),
                ),
                DraftField(
                  label: 'Description',
                  hint: 'Describe the item...',
                  value: d.description,
                  maxLines: 5,
                  caps: TextCapitalization.sentences,
                  onChanged: (v) => c.update((x) => x.copyWith(description: v)),
                ),
                const SizedBox(height: 4),
                Semantics(header: true, child: Text('Contact (for buyers)', style: textTheme.titleSmall)),
                const SizedBox(height: 10),
                DraftField(
                  label: 'Your name',
                  hint: 'e.g., Alex',
                  value: d.posterName,
                  caps: TextCapitalization.words,
                  onChanged: (v) => c.update((x) => x.copyWith(posterName: v)),
                ),
                DraftField(
                  label: 'Phone number',
                  hint: 'e.g., +44 7700 900000',
                  value: d.contactPhone,
                  keyboard: TextInputType.phone,
                  onChanged: (v) => c.update((x) => x.copyWith(contactPhone: v)),
                ),
                DraftField(
                  label: 'WhatsApp number (optional)',
                  hint: 'e.g., +44 7700 900000',
                  value: d.whatsAppNumber,
                  keyboard: TextInputType.phone,
                  onChanged: (v) => c.update((x) => x.copyWith(whatsAppNumber: v)),
                ),
                DraftField(
                  label: 'Link URL (optional)',
                  hint: 'https://...',
                  value: d.linkUrl,
                  error: e['linkUrl'],
                  keyboard: TextInputType.url,
                  onChanged: (v) => c.update((x) => x.copyWith(linkUrl: v), 'linkUrl'),
                ),
                DraftField(
                  label: 'Link display name (optional)',
                  hint: 'e.g., View on Gumtree',
                  value: d.linkDisplayName,
                  onChanged: (v) => c.update((x) => x.copyWith(linkDisplayName: v)),
                ),
                PhotoPickerGrid(
                  photos: d.photos,
                  max: kMaxMarketplacePhotos,
                  enabled: !busy,
                  onAdd: c.addPhotos,
                  onRemove: c.removePhoto,
                ),
                const SizedBox(height: 16),
                if (!editing)
                  Text('Your item will be reviewed by our team before going live.', style: textTheme.bodySmall),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: busy ? null : c.submit,
                  child: Text(busy ? s.status.submitLabel : (editing ? 'Save changes' : 'Submit Listing')),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
