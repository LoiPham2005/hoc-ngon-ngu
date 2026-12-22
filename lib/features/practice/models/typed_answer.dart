/// Chấm đáp án tự gõ ở bài luyện: không phân biệt hoa thường / khoảng trắng thừa.
///
/// - Romaji (Kana): chấp nhận các kiểu viết phổ biến (shi = si, tsu = tu, ん = n / nn…).
/// - Hán Việt: đúng 1 trong các âm (`Lạc / Nhạc`), chấp nhận 2 kiểu bỏ dấu (hoà = hòa);
///   chữ không có âm Hán Việt (`—`) → gõ `-` hoặc `—`.
abstract final class TypedAnswer {
  static bool romaji(String expected, String typed) {
    final t = _clean(typed);
    return t.isNotEmpty && romajiForms(expected).contains(t);
  }

  /// Các kiểu viết được chấp nhận của 1 âm: shi → shi, si.
  static Set<String> romajiForms(String romaji) =>
      _romajiAlternatives[romaji] ?? {romaji};

  static bool hanViet(String expected, String typed) {
    final t = _tone(_clean(typed));
    if (t.isEmpty) return false;
    if (expected.trim() == '—') return t == '-' || t == '—';
    return expected.split('/').map((e) => _tone(_clean(e))).contains(t);
  }

  static String _clean(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Đưa dấu thanh về 1 kiểu: "oà" → "òa", "uý" → "úy"…
  static String _tone(String s) {
    var out = s;
    for (final MapEntry(key: from, value: to) in _toneForms.entries) {
      out = out.replaceAll(from, to);
    }
    return out;
  }

  static const _toneForms = {
    'oà': 'òa',
    'oá': 'óa',
    'oả': 'ỏa',
    'oã': 'õa',
    'oạ': 'ọa',
    'oè': 'òe',
    'oé': 'óe',
    'oẻ': 'ỏe',
    'oẽ': 'õe',
    'oẹ': 'ọe',
    'uỳ': 'ùy',
    'uý': 'úy',
    'uỷ': 'ủy',
    'uỹ': 'ũy',
    'uỵ': 'ụy',
  };

  static const _romajiAlternatives = {
    'shi': {'shi', 'si'},
    'chi': {'chi', 'ti'},
    'tsu': {'tsu', 'tu'},
    'fu': {'fu', 'hu'},
    'ji': {'ji', 'zi', 'di'},
    'zu': {'zu', 'du'},
    'wo': {'wo', 'o'},
    'n': {'n', 'nn'},
  };
}
