import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../../../../core/config/app_config.dart';
import '../../../../shared/widgets/detail_widgets.dart';

class InlineRun {
  const InlineRun(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.strike = false,
    this.code = false,
    this.href,
  });

  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;
  final bool code;
  final Uri? href;
}

enum BlockKind { paragraph, heading1, heading2, heading3, quote, code, listItem }

sealed class HtmlBlock {
  const HtmlBlock();
}

class TextBlock extends HtmlBlock {
  const TextBlock(this.kind, this.runs, {this.indent = 0, this.marker});
  final BlockKind kind;
  final List<InlineRun> runs;
  final int indent;

  /// "•" or "1." for list items.
  final String? marker;

  String get plainText => runs.map((r) => r.text).join();
}

class ImageBlock extends HtmlBlock {
  const ImageBlock(this.url, this.alt);
  final Uri url;
  final String alt;
}

class RuleBlock extends HtmlBlock {
  const RuleBlock();
}

/// Turns stored article HTML into plain blocks. Nothing executable survives: unknown tags
/// keep only their text, dangerous ones are dropped whole, and only safe link schemes are kept.
class SafeHtmlParser {
  SafeHtmlParser({Uri? base}) : _base = base ?? Uri.parse(AppConfig.websiteUrl);

  final Uri _base;

  static const _dropped = {
    'script',
    'style',
    'iframe',
    'object',
    'embed',
    'form',
    'input',
    'button',
    'select',
    'textarea',
    'svg',
    'math',
    'noscript',
    'template',
    'video',
    'audio',
    'canvas',
    'link',
    'meta',
    'head',
    'title',
  };
  static const _blocks = {
    'p',
    'div',
    'section',
    'article',
    'header',
    'footer',
    'main',
    'aside',
    'figure',
    'figcaption',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'blockquote',
    'pre',
    'ul',
    'ol',
    'li',
    'table',
    'thead',
    'tbody',
    'tr',
    'hr',
    'img',
    'dl',
    'dt',
    'dd',
    'details',
    'summary',
  };

  final List<HtmlBlock> _out = [];
  List<InlineRun> _runs = [];
  BlockKind _kind = BlockKind.paragraph;
  int _indent = 0;
  String? _marker;

  List<HtmlBlock> parse(String html) {
    _out.clear();
    _runs = [];
    final frag = html_parser.parseFragment(html);
    _children(frag, const _Style());
    _flush();
    return List.unmodifiable(_out);
  }

  Uri? safeLink(String? raw) {
    final v = raw?.trim() ?? '';
    if (v.isEmpty || v.startsWith('#')) return null;
    final u = Uri.tryParse(v);
    if (u == null) return null;
    if (!u.hasScheme) return v.startsWith('/') && !v.startsWith('//') ? _base.resolveUri(u) : null;
    return const {'http', 'https', 'mailto', 'tel'}.contains(u.scheme.toLowerCase()) ? u : null;
  }

  Uri? _safeImage(String? raw) {
    final u = safeLink(raw);
    return u != null && (u.scheme == 'https' || u.scheme == 'http') ? u : null;
  }

  void _flush() {
    final text = _runs.map((r) => r.text).join();
    if (text.trim().isNotEmpty) {
      final runs = _trimRuns(_runs);
      _out.add(TextBlock(_kind, runs, indent: _indent, marker: _marker));
    }
    _runs = [];
    _marker = null;
  }

  static List<InlineRun> _trimRuns(List<InlineRun> runs) {
    final r = [...runs];
    while (r.isNotEmpty && r.first.text.trim().isEmpty && r.first.text != '\n') {
      r.removeAt(0);
    }
    while (r.isNotEmpty && r.last.text.trim().isEmpty) {
      r.removeLast();
    }
    if (r.isEmpty) return r;
    r[0] = _withText(r.first, r.first.text.trimLeft());
    r[r.length - 1] = _withText(r.last, r.last.text.trimRight());
    return r;
  }

  static InlineRun _withText(InlineRun r, String t) => InlineRun(
    t,
    bold: r.bold,
    italic: r.italic,
    underline: r.underline,
    strike: r.strike,
    code: r.code,
    href: r.href,
  );

  void _children(dom.Node node, _Style style) {
    for (final c in node.nodes) {
      _node(c, style);
    }
  }

  void _text(String raw, _Style s) {
    final t = s.pre ? raw : raw.replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return;
    _runs.add(
      InlineRun(
        t,
        bold: s.bold,
        italic: s.italic,
        underline: s.underline,
        strike: s.strike,
        code: s.code,
        href: s.href,
      ),
    );
  }

  void _block(BlockKind kind, void Function() body, {int indent = 0, String? marker}) {
    _flush();
    final prevKind = _kind;
    final prevIndent = _indent;
    _kind = kind;
    _indent = indent;
    _marker = marker;
    body();
    _flush();
    _kind = prevKind;
    _indent = prevIndent;
  }

  void _node(dom.Node n, _Style s) {
    if (n is dom.Text) return _text(n.text, s);
    if (n is! dom.Element) return;
    final tag = n.localName?.toLowerCase() ?? '';
    if (_dropped.contains(tag)) return;
    switch (tag) {
      case 'br':
        _runs.add(const InlineRun('\n'));
      case 'hr':
        _flush();
        _out.add(const RuleBlock());
      case 'img':
        final u = _safeImage(n.attributes['src']);
        if (u != null) {
          _flush();
          _out.add(ImageBlock(u, n.attributes['alt'] ?? ''));
        }
      case 'h1' || 'h2':
        _block(BlockKind.heading1, () => _children(n, s.copyWith(bold: true)));
      case 'h3':
        _block(BlockKind.heading2, () => _children(n, s.copyWith(bold: true)));
      case 'h4' || 'h5' || 'h6':
        _block(BlockKind.heading3, () => _children(n, s.copyWith(bold: true)));
      case 'blockquote':
        _block(BlockKind.quote, () => _children(n, s.copyWith(italic: true)));
      case 'pre':
        _block(BlockKind.code, () => _children(n, s.copyWith(code: true, pre: true)));
      case 'ul' || 'ol':
        _flush();
        var i = 0;
        for (final li in n.children.where((c) => c.localName == 'li')) {
          i++;
          _block(BlockKind.listItem, () => _listItem(li, s), indent: s.depth + 1, marker: tag == 'ol' ? '$i.' : '•');
        }
      case 'tr':
        _block(BlockKind.paragraph, () {
          var first = true;
          for (final cell in n.children.where((c) => c.localName == 'td' || c.localName == 'th')) {
            if (!first) _runs.add(const InlineRun('  |  '));
            first = false;
            _children(cell, cell.localName == 'th' ? s.copyWith(bold: true) : s);
          }
        });
      case 'strong' || 'b':
        _children(n, s.copyWith(bold: true));
      case 'em' || 'i' || 'cite':
        _children(n, s.copyWith(italic: true));
      case 'u' || 'ins':
        _children(n, s.copyWith(underline: true));
      case 's' || 'strike' || 'del':
        _children(n, s.copyWith(strike: true));
      case 'code' || 'kbd' || 'samp':
        _children(n, s.copyWith(code: true));
      case 'a':
        final href = safeLink(n.attributes['href']);
        _children(n, href == null ? s : s.copyWith(href: href, underline: true));
      default:
        if (_blocks.contains(tag)) {
          _block(_kind == BlockKind.listItem ? BlockKind.listItem : BlockKind.paragraph, () => _children(n, s));
        } else {
          _children(n, s);
        }
    }
  }

  void _listItem(dom.Element li, _Style s) {
    for (final c in li.nodes) {
      if (c is dom.Element && (c.localName == 'ul' || c.localName == 'ol')) {
        _flush();
        _node(c, s.copyWith(depth: s.depth + 1));
      } else if (c is dom.Element && c.localName == 'p') {
        _children(c, s);
      } else {
        _node(c, s);
      }
    }
  }
}

class _Style {
  const _Style({
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.strike = false,
    this.code = false,
    this.pre = false,
    this.href,
    this.depth = 0,
  });

  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;
  final bool code;
  final bool pre;
  final Uri? href;
  final int depth;

  _Style copyWith({
    bool? bold,
    bool? italic,
    bool? underline,
    bool? strike,
    bool? code,
    bool? pre,
    Uri? href,
    int? depth,
  }) => _Style(
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    underline: underline ?? this.underline,
    strike: strike ?? this.strike,
    code: code ?? this.code,
    pre: pre ?? this.pre,
    href: href ?? this.href,
    depth: depth ?? this.depth,
  );
}

/// Renders article HTML as native text and images. No WebView, no scripts.
class SafeHtml extends StatefulWidget {
  const SafeHtml(this.html, {super.key});
  final String html;

  @override
  State<SafeHtml> createState() => _SafeHtmlState();
}

class _SafeHtmlState extends State<SafeHtml> {
  late List<HtmlBlock> _blocks = SafeHtmlParser().parse(widget.html);
  final List<TapGestureRecognizer> _taps = [];

  @override
  void didUpdateWidget(SafeHtml old) {
    super.didUpdateWidget(old);
    if (old.html != widget.html) _blocks = SafeHtmlParser().parse(widget.html);
  }

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  TextSpan _span(InlineRun r, TextStyle base, Color link) {
    var st = base.copyWith(
      fontWeight: r.bold ? FontWeight.w700 : null,
      fontStyle: r.italic ? FontStyle.italic : null,
      fontFamily: r.code ? 'monospace' : null,
      decoration: TextDecoration.combine([
        if (r.underline) TextDecoration.underline,
        if (r.strike) TextDecoration.lineThrough,
      ]),
    );
    TapGestureRecognizer? tap;
    if (r.href != null) {
      st = st.copyWith(color: link);
      final href = r.href!;
      tap = TapGestureRecognizer()..onTap = () => openExternal(context, href);
      _taps.add(tap);
    }
    return TextSpan(text: r.text, style: st, recognizer: tap);
  }

  @override
  Widget build(BuildContext context) {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final link = theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in _blocks)
          switch (b) {
            RuleBlock() => const Divider(height: 32),
            ImageBlock(:final url, :final alt) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Semantics(
                  image: true,
                  label: alt.isEmpty ? null : alt,
                  child: CachedNetworkImage(
                    imageUrl: url.toString(),
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            TextBlock() => _textBlock(b, text, theme, link),
          },
      ],
    );
  }

  Widget _textBlock(TextBlock b, TextTheme text, ThemeData theme, Color link) {
    final base =
        switch (b.kind) {
          BlockKind.heading1 => text.titleLarge,
          BlockKind.heading2 => text.titleMedium,
          BlockKind.heading3 => text.titleSmall,
          BlockKind.code => text.bodyMedium?.copyWith(fontFamily: 'monospace'),
          _ => text.bodyLarge,
        } ??
        const TextStyle();
    final rich = Text.rich(TextSpan(children: [for (final r in b.runs) _span(r, base, link)]));
    final heading = b.kind == BlockKind.heading1 || b.kind == BlockKind.heading2 || b.kind == BlockKind.heading3;
    Widget child = heading ? Semantics(header: true, child: rich) : rich;
    if (b.kind == BlockKind.listItem) {
      child = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 22, child: Text(b.marker ?? '', style: base)),
          Expanded(child: child),
        ],
      );
    } else if (b.kind == BlockKind.quote) {
      child = Container(
        padding: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3)),
        ),
        child: child,
      );
    } else if (b.kind == BlockKind.code) {
      child = Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: child),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: 16.0 * (b.indent > 0 ? b.indent - 1 : 0), top: heading ? 12 : 0, bottom: 10),
      child: child,
    );
  }
}
