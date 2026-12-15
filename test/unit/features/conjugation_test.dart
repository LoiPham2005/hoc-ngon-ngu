import 'package:flutter_test/flutter_test.dart';
import 'package:lingua/features/japanese/models/conjugation.dart';

Conjugable _c(String word, String reading, WordClass cls) =>
    Conjugable(word: word, reading: reading, meaning: '', wordClass: cls);

Conjugable _v(String word, String reading) =>
    _c(word, reading, Conjugable.verbClass(word, reading));

void main() {
  group('nhóm động từ', () {
    test('nhận đúng nhóm, kể cả ngoại lệ -iる/-eる nhóm 1', () {
      expect(Conjugable.verbClass('食べる', 'たべる'), WordClass.ichidan);
      expect(Conjugable.verbClass('見る', 'みる'), WordClass.ichidan);
      expect(Conjugable.verbClass('変える', 'かえる'), WordClass.ichidan);
      expect(Conjugable.verbClass('帰る', 'かえる'), WordClass.godan);
      expect(Conjugable.verbClass('入る', 'はいる'), WordClass.godan);
      expect(Conjugable.verbClass('乗る', 'のる'), WordClass.godan);
      expect(Conjugable.verbClass('する', 'する'), WordClass.suru);
      expect(Conjugable.verbClass('来る', 'くる'), WordClass.kuru);
    });
  });

  group('chia đúng', () {
    void check(Conjugable c, Map<ConjForm, String> expected) {
      for (final MapEntry(key: f, value: v) in expected.entries) {
        expect(c.conjugate(f).word, v, reason: '${c.word} ${f.name}');
      }
    }

    test('nhóm 1: biến âm て / た', () {
      const te = ConjForm.te;
      const ta = ConjForm.ta;
      for (final (w, r, t, a) in [
        ('書く', 'かく', '書いて', '書いた'),
        ('泳ぐ', 'およぐ', '泳いで', '泳いだ'),
        ('話す', 'はなす', '話して', '話した'),
        ('待つ', 'まつ', '待って', '待った'),
        ('買う', 'かう', '買って', '買った'),
        ('帰る', 'かえる', '帰って', '帰った'),
        ('飲む', 'のむ', '飲んで', '飲んだ'),
        ('選ぶ', 'えらぶ', '選んで', '選んだ'),
        ('行く', 'いく', '行って', '行った'),
      ]) {
        check(_v(w, r), {te: t, ta: a});
      }
    });

    test('nhóm 1: các dạng còn lại', () {
      check(_v('飲む', 'のむ'), {
        ConjForm.masu: '飲みます',
        ConjForm.masen: '飲みません',
        ConjForm.mashita: '飲みました',
        ConjForm.nai: '飲まない',
        ConjForm.nakatta: '飲まなかった',
        ConjForm.potential: '飲める',
        ConjForm.volitional: '飲もう',
      });
      check(_v('買う', 'かう'), {ConjForm.nai: '買わない'});
      check(_v('ある', 'ある'), {
        ConjForm.nai: 'ない',
        ConjForm.nakatta: 'なかった',
        ConjForm.masu: 'あります',
      });
    });

    test('nhóm 2, する, 来る', () {
      check(_v('食べる', 'たべる'), {
        ConjForm.masu: '食べます',
        ConjForm.te: '食べて',
        ConjForm.nai: '食べない',
        ConjForm.potential: '食べられる',
        ConjForm.volitional: '食べよう',
      });
      check(_v('する', 'する'), {
        ConjForm.masu: 'します',
        ConjForm.te: 'して',
        ConjForm.nai: 'しない',
        ConjForm.potential: 'できる',
        ConjForm.volitional: 'しよう',
      });
      final kuru = _v('来る', 'くる');
      expect(kuru.conjugate(ConjForm.masu), (word: '来ます', reading: 'きます'));
      expect(kuru.conjugate(ConjForm.nai), (word: '来ない', reading: 'こない'));
      expect(kuru.conjugate(ConjForm.volitional).reading, 'こよう');
      expect(kuru.label(kuru.conjugate(ConjForm.nai)), '来ない（こない）');
    });

    test('tính từ い / な, kể cả いい', () {
      check(_c('高い', 'たかい', WordClass.iAdj), {
        ConjForm.nai: '高くない',
        ConjForm.ta: '高かった',
        ConjForm.nakatta: '高くなかった',
        ConjForm.te: '高くて',
        ConjForm.adverb: '高く',
      });
      check(_c('いい', 'いい', WordClass.iAdj), {
        ConjForm.nai: 'よくない',
        ConjForm.ta: 'よかった',
      });
      check(_c('静か', 'しずか', WordClass.naAdj), {
        ConjForm.nai: '静かじゃない',
        ConjForm.ta: '静かだった',
        ConjForm.te: '静かで',
        ConjForm.adverb: '静かに',
      });
    });
  });

  group('đáp án nhiễu', () {
    test('là lỗi người học hay mắc, không trùng đáp án đúng', () {
      expect(_v('食べる', 'たべる').decoy(ConjForm.te)?.word, '食べって');
      expect(_v('帰る', 'かえる').decoy(ConjForm.masu)?.word, '帰ます');
      expect(_v('書く', 'かく').decoy(ConjForm.te)?.word, '書って');
      expect(_v('行く', 'いく').decoy(ConjForm.te)?.word, '行いて');
      expect(_v('食べる', 'たべる').decoy(ConjForm.potential), isNull);
      expect(_v('買う', 'かう').decoy(ConjForm.nai)?.word, '買あない');
      expect(
        _c('きれい', 'きれい', WordClass.naAdj).decoy(ConjForm.nai)?.word,
        'きれくない',
      );
      expect(
        _c('いい', 'いい', WordClass.iAdj).decoy(ConjForm.nai)?.word,
        'いいじゃない',
      );
      final kuru = _v('来る', 'くる');
      expect(kuru.label(kuru.decoy(ConjForm.nai)!), '来ない（きない）');
    });

    test('động từ không chủ ý bỏ thể khả năng / ý chí', () {
      expect(_v('降る', 'ふる').forms, isNot(contains(ConjForm.potential)));
      expect(_v('飲む', 'のむ').forms, contains(ConjForm.potential));
    });
  });
}
