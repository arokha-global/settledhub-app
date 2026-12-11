import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _gbp = NumberFormat.currency(locale: 'en_GB', symbol: '£', decimalDigits: 0);
  static final DateFormat _day = DateFormat('d MMM yyyy');

  static String gbp(num? v) => v == null ? '—' : _gbp.format(v);

  static final NumberFormat _gbp2 = NumberFormat.currency(locale: 'en_GB', symbol: '£', decimalDigits: 2);

  /// Marketplace prices are stored in pence: 1250 -> "£12.50", 0 -> "Free".
  static String pence(num? v) {
    if (v == null) return 'Price on request';
    if (v == 0) return 'Free';
    return v % 100 == 0 ? _gbp.format(v / 100) : _gbp2.format(v / 100);
  }

  /// Pence shown with pence, as the website does for event tickets: 500 -> "£5.00".
  static String pence2(num? v) => v == null ? '—' : _gbp2.format(v / 100);

  /// Annual salary in pounds: 28000 -> "£28k".
  static String salaryK(num v) => v >= 1000 ? '£${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k' : _gbp.format(v);

  static String perWeek(num? v) => v == null ? 'Price on request' : '${gbp(v)}/week';

  static String date(DateTime? d) => d == null ? '—' : _day.format(d);

  static String relative(DateTime? d, [DateTime? now]) {
    if (d == null) return '';
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _day.format(d);
  }

  /// "PRIVATE_ROOM" / "private-room" -> "Private room"
  static String label(String? raw) {
    final s = (raw ?? '').trim().replaceAll(RegExp(r'[_-]+'), ' ').toLowerCase();
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }

  static String initials(String? name) {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
