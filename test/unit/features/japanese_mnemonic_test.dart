import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lingua/features/japanese/models/kana_mnemonic.dart';
import 'package:lingua/features/japanese/models/kana_model.dart';

void main() {
  test('mọi chữ Kana (kể cả âm đục) đều có mẹo nhớ vi + en', () {
    for (final script in KanaScript.values) {
      for (final kana in KanaTable.all(script, withDakuten: true)) {
        final m = KanaMnemonic.of(kana);
        expect(m, isNotNull, reason: kana.char);
        expect(m!.vi, isNotEmpty, reason: kana.char);
        expect(m.en, isNotEmpty, reason: kana.char);
      }
    }
  });

  test('âm đục dùng mẹo của chữ gốc', () {
    expect(
      KanaMnemonic.of(const Kana('が', 'ga', KanaScript.hiragana))!.vi,
      startsWith('Là か thêm dấu ゛'),
    );
    expect(
      KanaMnemonic.of(const Kana('ぱ', 'pa', KanaScript.hiragana))!.vi,
      startsWith('Là は thêm dấu ゜'),
    );
    expect(
      KanaMnemonic.of(const Kana('パ', 'pa', KanaScript.katakana))!.vi,
      startsWith('Là ハ thêm dấu ゜'),
    );
  });

  test('mọi chữ Kanji đều có mẹo nhớ vi + en', () {
    final list =
        jsonDecode(File('assets/japanese/kanji.json').readAsStringSync())
            as List;
    for (final k in list.cast<Map<String, dynamic>>()) {
      expect(
        k['mn'],
        isA<String>().having((s) => s.isNotEmpty, 'vi', true),
        reason: k['k'] as String,
      );
      expect(
        k['mnEn'],
        isA<String>().having((s) => s.isNotEmpty, 'en', true),
        reason: k['k'] as String,
      );
    }
  });
}
