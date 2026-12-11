/// Lenient JSON readers. The backend returns Mongo documents whose optional
/// fields may be missing, null, numbers sent as strings, or dates as ISO text,
/// so every model reads through these instead of hard casts.
class J {
  J._();

  static Map<String, dynamic> map(dynamic v) {
    if (v is Map<String, dynamic>) return v;
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
    return <String, dynamic>{};
  }

  static List<dynamic> list(dynamic v) => v is List ? v : const [];

  static List<Map<String, dynamic>> maps(dynamic v) =>
      list(v).map(map).toList(growable: false);

  static String str(dynamic v, [String fallback = '']) {
    if (v == null) return fallback;
    final s = v.toString();
    return s.isEmpty ? fallback : s;
  }

  static String? strOrNull(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static double dbl(dynamic v, [double fallback = 0]) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  static double? dblOrNull(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static int integer(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  static bool boolean(dynamic v, [bool fallback = false]) {
    if (v is bool) return v;
    if (v is String) return v.toLowerCase() == 'true';
    if (v is num) return v != 0;
    return fallback;
  }

  static DateTime? date(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString())?.toLocal();
  }

  /// Calendar dates (deadlines, move-in / available-from) are stored as
  /// midnight UTC. Keep the UTC day so it is not shifted a day back west of UK.
  static DateTime? dateOnly(dynamic v) {
    if (v == null) return null;
    final p = v is DateTime ? v : DateTime.tryParse(v.toString());
    if (p == null) return null;
    // "2026-12-01T00:00:00Z" parses as UTC; a bare "2026-12-01" as local — use its own day either way.
    return DateTime(p.year, p.month, p.day);
  }

  /// Mongo ids arrive as a string, `{ _id }` (populated) or `{ $oid }`.
  static String id(dynamic v) {
    if (v == null) return '';
    if (v is Map) return str(v['_id'] ?? v['id'] ?? v[r'$oid']);
    return v.toString();
  }

  /// The `data` of a `{ data: ... }` envelope, or the body itself.
  /// Id of a reference that may be a plain id or a populated document.
  static String? refId(dynamic v) {
    if (v is Map) return strOrNull(v['_id'] ?? v['id']);
    return strOrNull(v);
  }

  static dynamic unwrap(dynamic body) {
    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }

  static List<String> strings(dynamic v) =>
      list(v).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();

  /// First non-empty value among [keys] in [m].
  static dynamic pick(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().isNotEmpty) return v;
    }
    return null;
  }
}

/// A page of results from a `{ data, meta: { total, page, limit } }` list endpoint
/// (older endpoints put total/page/limit next to data).
class Paged<T> {
  const Paged({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<T> items;
  final int total;
  final int page;
  final int limit;

  bool get hasMore => page * limit < total;

  static Paged<T> fromJson<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) parse, {
    int page = 1,
    int limit = 20,
  }) {
    if (raw is List) {
      final items = raw.map((e) => parse(J.map(e))).toList();
      return Paged(items: items, total: items.length, page: 1, limit: items.length);
    }
    final m = J.map(raw);
    final meta = m['meta'] is Map ? J.map(m['meta']) : m;
    final items = J.maps(m['data'] ?? m['items'] ?? m['results']).map(parse).toList();
    return Paged(
      items: items,
      total: J.integer(meta['total'], items.length),
      page: J.integer(meta['page'], page),
      limit: J.integer(meta['limit'], limit),
    );
  }
}

/// A page from a cursor-paginated endpoint: `{ data, meta: { cursor?, limit } }`.
/// `meta.cursor` is present only when there are more results (e.g. GET /v1/jobs).
class CursorPage<T> {
  const CursorPage({required this.items, this.nextCursor});

  final List<T> items;
  final String? nextCursor;

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;

  static CursorPage<T> fromJson<T>(dynamic raw, T Function(Map<String, dynamic>) parse) {
    final m = J.map(raw);
    final meta = J.map(m['meta']);
    return CursorPage(
      items: J.maps(m['data']).map(parse).toList(),
      nextCursor: J.strOrNull(meta['cursor']),
    );
  }
}
