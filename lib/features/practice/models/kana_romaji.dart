import 'package:lingua/features/japanese/models/kana_model.dart';
import 'package:lingua/features/practice/models/typed_answer.dart';

/// Từ / câu viết bằng kana ↔ romaji: hiện đáp án và chấm chữ người học gõ.
///
/// Chấp nhận các kiểu viết phổ biến: si = shi, nn / n' = ん, tcha = ccha, ō = ou / oo,
/// ko-hi- = koohii, trợ từ は = wa / ha. Bỏ qua hoa thường, khoảng trắng, dấu câu.
abstract final class KanaRomaji {
  /// Romaji chuẩn để hiện đáp án: `これは なんですか。` → `korewa nandesuka` (tách theo cụm).
  static String of(String kana) => [
    for (final word in _words(kana))
      _syllables(word).map((s) => s.first).join(),
  ].join(' ');

  static bool matches(String kana, String typed) {
    final pattern = [
      for (final word in _words(kana))
        for (final forms in _syllables(word))
          '(?:${forms.map(RegExp.escape).join('|')})',
    ].join();
    return RegExp('^$pattern\$').hasMatch(_clean(typed));
  }

  static final _punctuation = RegExp(r"[\s、。？！…,.?!'’]+");

  static Iterable<String> _words(String kana) =>
      kana.split(_punctuation).where((w) => w.isNotEmpty);

  /// Nguyên âm dài viết dấu gạch (ō) → `o:`; [_syllables] nhận `:` ở chỗ kéo dài.
  static String _clean(String typed) {
    var out = typed.toLowerCase().replaceAll(_punctuation, '');
    const long = {'ā': 'a:', 'ī': 'i:', 'ū': 'u:', 'ē': 'e:', 'ō': 'o:'};
    for (final MapEntry(key: from, value: to) in long.entries) {
      out = out.replaceAll(from, to);
    }
    return out;
  }

  static final _table = {
    for (final k in KanaTable.of(KanaScript.hiragana, KanaSet.all))
      k.char: k.romaji,
  };

  static const _smallY = {'ゃ': 'a', 'ゅ': 'u', 'ょ': 'o'};

  /// Âm ghép chỉ có trong từ mượn.
  static const _loan = {
    'てぃ': ['ti', 'thi'],
    'ちぇ': ['che', 'tye'],
    'ふぁ': ['fa'],
  };

  static const _smallYForms = {
    'shi': ['sh', 'sy'],
    'chi': ['ch', 'ty', 'cy'],
    'ji': ['j', 'zy', 'jy'],
  };

  static String _hiragana(String s) => String.fromCharCodes([
    for (final c in s.codeUnits) c >= 0x30a1 && c <= 0x30f6 ? c - 0x60 : c,
  ]);

  /// Các cách gõ của từng âm trong 1 từ; cách đầu tiên là cách chuẩn.
  static List<List<String>> _syllables(String word) {
    final kana = _hiragana(word);
    final out = <List<String>>[];
    var doubled = false; // vừa gặp っ
    for (var i = 0; i < kana.length; i++) {
      final char = kana[i];
      final next = i + 1 < kana.length ? kana[i + 1] : '';
      if (char == 'っ') {
        doubled = true;
        continue;
      }
      final before = out.isEmpty ? '' : out.last.first;
      final vowel = before.isEmpty ? '' : before[before.length - 1];
      List<String> forms;
      if (char == 'ー') {
        forms = [vowel, '-', ':'];
      } else if (char == 'ん') {
        final after = _table[next] ?? '';
        forms = [
          // n' trước nguyên âm / y: こんや = kon'ya. Chữ gõ vào đã bỏ dấu '.
          if (after.startsWith(RegExp('[aiueoy]'))) "n'",
          'n',
          'nn',
          if (after.startsWith(RegExp('[bpm]'))) 'm',
        ];
      } else if (_loan[char + next] case final loan?) {
        forms = loan;
        i++;
      } else {
        final romaji = _table[char]!;
        if (_smallY[next] case final v?) {
          final heads =
              _smallYForms[romaji] ??
              ['${romaji.substring(0, romaji.length - 1)}y'];
          forms = [for (final h in heads) '$h$v'];
          i++;
        } else if (char == 'は' &&
            i == kana.length - 1 &&
            i > 0 &&
            kana != 'はは') {
          // Cuối cụm = trợ từ (これは, こんにちは); chỉ はは (mẹ) là không phải.
          forms = ['wa', 'ha'];
        } else {
          forms = [
            romaji,
            ...TypedAnswer.romajiForms(romaji).where((f) => f != romaji),
            // Kéo dài âm trước: おう / おお = ō, えい = ē…
            if (romaji.length == 1 &&
                (romaji == vowel ||
                    vowel == 'o' && romaji == 'u' ||
                    vowel == 'e' && romaji == 'i'))
              ':',
          ];
        }
      }
      if (doubled) {
        forms = [
          for (final f in forms) ...[
            if (f.startsWith('ch')) 't$f',
            '${f[0]}$f',
          ],
        ];
        doubled = false;
      }
      out.add(forms);
    }
    return out;
  }
}
