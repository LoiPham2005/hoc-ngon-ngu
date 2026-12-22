import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/lessons/providers/lesson_provider.dart';
import 'package:lingua/features/practice/models/kana_romaji.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('romaji chuẩn để hiện đáp án', () {
    const cases = {
      'かぞく': 'kazoku',
      'がっこう': 'gakkou',
      'ざっし': 'zasshi',
      'マッチ': 'matchi',
      'コーヒー': 'koohii',
      'りょこう': 'ryokou',
      'じゃあ、また。': 'jaa mata',
      'きんえん': "kin'en",
      'パーティー': 'paatii',
      'はは': 'haha',
      'は': 'ha',
      'こんにちは。': 'konnichiwa',
      'これは なんですか。': 'korewa nandesuka',
    };
    for (final MapEntry(key: kana, value: romaji) in cases.entries) {
      expect(KanaRomaji.of(kana), romaji, reason: kana);
    }
  });

  test('chấp nhận nhiều kiểu gõ', () {
    const cases = {
      'がっこう': ['gakkou', 'GAKKOU', 'gakkō', ' gak kou '],
      'おおきい': ['ookii', 'ōkii', 'ōkī'],
      'せんせい': ['sensei', 'sensē', 'sennsei'],
      'コーヒー': ['koohii', 'ko-hi-', 'kōhī'],
      'マッチ': ['matchi', 'macchi', 'matti'],
      'しんぶん': ['shinbun', 'shimbun', 'sinbun', 'sinnbunn'],
      'きんえん': ['kinen', "kin'en", 'kinnen'],
      'こんにちは。': ['konnichiwa', 'konnichiha', 'konnnitiha'],
      'おちゃを ください。': ['ocha o kudasai', 'ochawokudasai.', 'otya wo kudasai'],
    };
    for (final MapEntry(key: kana, value: typed) in cases.entries) {
      for (final t in typed) {
        expect(KanaRomaji.matches(kana, t), isTrue, reason: '$kana ← $t');
      }
    }
  });

  test('sai thì chấm sai', () {
    const cases = {
      'がっこう': ['gakou', 'gakko', 'kakkou', '', 'gakkouu'],
      'コーヒー': ['kohi'],
      'こんにちは。': ['konichiwa'],
      'はは': ['hawa', 'ha'],
      'おばあさん': ['obasan'],
    };
    for (final MapEntry(key: kana, value: typed) in cases.entries) {
      for (final t in typed) {
        expect(KanaRomaji.matches(kana, t), isFalse, reason: '$kana ← $t');
      }
    }
  });

  test(
    'mọi từ + câu trong app đều có romaji, gõ đúng đáp án là đúng',
    () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final words = await c.read(vocabTopicsProvider(Course.ja).future);
      final phrases = await c.read(phraseTopicsProvider(Course.ja).future);
      final readings = [
        for (final t in words) ...t.items.map((w) => w.reading),
        for (final t in phrases) ...t.items.map((p) => p.reading!),
      ];
      expect(readings.length, greaterThan(800));
      for (final kana in readings) {
        final romaji = KanaRomaji.of(kana);
        expect(romaji, matches(RegExp(r"^[a-z' ]+$")), reason: kana);
        expect(KanaRomaji.matches(kana, romaji), isTrue, reason: kana);
      }
    },
  );
}
