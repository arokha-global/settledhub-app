import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/listing_drafts.dart';

/// Text field that keeps its own controller so prefilled values (editing, postcode lookup) show up.
class DraftField extends StatefulWidget {
  const DraftField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.error,
    this.hint,
    this.helper,
    this.keyboard,
    this.maxLines = 1,
    this.maxLength,
    this.formatters,
    this.caps = TextCapitalization.none,
    this.enabled = true,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? error;
  final String? hint;
  final String? helper;
  final TextInputType? keyboard;
  final int maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization caps;
  final bool enabled;

  @override
  State<DraftField> createState() => _DraftFieldState();
}

class _DraftFieldState extends State<DraftField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(DraftField old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) {
      _c.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: _c,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
      keyboardType: widget.keyboard,
      maxLines: widget.maxLines,
      minLines: widget.maxLines > 1 ? 3 : 1,
      maxLength: widget.maxLength,
      inputFormatters: widget.formatters,
      textCapitalization: widget.caps,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helper,
        helperMaxLines: 2,
        errorText: widget.error,
        errorMaxLines: 2,
        alignLabelWithHint: widget.maxLines > 1,
      ),
    ),
  );
}

class OptionDropdown extends StatelessWidget {
  const OptionDropdown({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.hint,
    this.error,
    this.allowNone = false,
  });

  final String label;
  final List<(String, String)> options;
  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? error;

  /// Adds a "None" item that clears the value.
  final bool allowNone;

  @override
  Widget build(BuildContext context) {
    final known = options.any((o) => o.$1 == value);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label:$value'),
        initialValue: known ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, errorText: error),
        hint: hint == null ? null : Text(hint!),
        items: [
          if (allowNone) const DropdownMenuItem(value: '', child: Text('None')),
          for (final (v, l) in options) DropdownMenuItem(value: v, child: Text(l)),
        ],
        onChanged: (v) => onChanged(v ?? ''),
      ),
    );
  }
}

class ChipGroup extends StatelessWidget {
  const ChipGroup({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<String> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final o in options)
              FilterChip(
                label: Text(o),
                selected: selected.contains(o),
                onSelected: (on) => onChanged(on ? [...selected, o] : selected.where((x) => x != o).toList()),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Picks images (PNG/JPG/GIF/WebP, up to 5 MB each) and shows them with remove buttons.
class PhotoPickerGrid extends StatelessWidget {
  const PhotoPickerGrid({
    super.key,
    required this.photos,
    required this.max,
    required this.onAdd,
    required this.onRemove,
    this.error,
    this.enabled = true,
  });

  final List<DraftPhoto> photos;
  final int max;
  final ValueChanged<List<DraftPhoto>> onAdd;
  final ValueChanged<int> onRemove;
  final String? error;
  final bool enabled;

  Future<void> _pick(BuildContext context) async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: true, withData: kIsWeb);
    if (res == null || !context.mounted) return;
    final ok = <DraftPhoto>[];
    var tooBig = 0;
    for (final f in res.files) {
      if (f.size > kMaxPhotoBytes) {
        tooBig++;
        continue;
      }
      if (f.path == null && f.bytes == null) continue;
      ok.add(DraftPhoto.local(name: f.name, path: kIsWeb ? null : f.path, bytes: f.bytes));
    }
    final room = max - photos.length;
    if (ok.length > room) ok.removeRange(room, ok.length);
    onAdd(ok);
    final notes = [
      if (tooBig > 0)
        '$tooBig photo${tooBig == 1 ? ' is' : 's are'} over 5MB and ${tooBig == 1 ? 'was' : 'were'} skipped.',
      if (res.files.length - tooBig > room) 'Only $max photos are allowed.',
    ];
    if (notes.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(notes.join(' '))));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final full = photos.length >= max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Photos', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text('PNG, JPG up to 5MB each (max $max photos)', style: theme.textTheme.bodySmall),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final (i, p) in photos.indexed)
              Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: _thumb(context, p)),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IconButton.filledTonal(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Remove photo ${i + 1}',
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: enabled ? () => onRemove(i) : null,
                    ),
                  ),
                  if (i == 0)
                    Positioned(
                      left: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                        child: const Text('Cover', style: TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    ),
                ],
              ),
            if (!full)
              Semantics(
                button: true,
                label: photos.isEmpty ? 'Add photos' : 'Add more photos',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: enabled ? () => _pick(context) : null,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.colors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: error == null ? context.colors.primary : theme.colorScheme.error),
                    ),
                    child: Center(child: Icon(Icons.add_a_photo_outlined, color: context.colors.primary)),
                  ),
                ),
              ),
          ],
        ),
        if (full)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Maximum $max photos', style: theme.textTheme.bodySmall),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
          ),
      ],
    );
  }

  Widget _thumb(BuildContext context, DraftPhoto p) {
    if (p.url != null) {
      return CachedNetworkImage(
        imageUrl: p.url!,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => ColoredBox(color: context.colors.primaryLight),
      );
    }
    if (p.bytes != null) return Image.memory(Uint8List.fromList(p.bytes!), fit: BoxFit.cover);
    if (p.path != null && !kIsWeb) return Image.file(File(p.path!), fit: BoxFit.cover);
    return ColoredBox(color: context.colors.primaryLight);
  }
}
