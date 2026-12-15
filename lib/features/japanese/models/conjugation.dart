import 'package:lingua/features/lessons/models/lesson_model.dart';
import 'package:lingua/gen/l10n/app_localizations.dart';

/// Loại từ chia được: động từ nhóm 1 / 2 / 3 (する, 来る), tính từ い / な.
enum WordClass {
  godan,
  ichidan,
  suru,
  kuru,
  iAdj,
  naAdj;

  String label(AppLocalizations l10n) => switch (this) {
    godan => l10n.conj_class_godan,
    ichidan => l10n.conj_class_ichidan,
    suru => l10n.conj_class_suru,
    kuru => l10n.conj_class_kuru,
    iAdj => l10n.conj_class_iAdj,
    naAdj => l10n.conj_class_naAdj,
  };
}

/// Dạng chia. Động từ dùng [verbForms], tính từ dùng [adjForms].
enum ConjForm {
  masu,
  masen,
  mashita,
  te,
  ta,
  nai,
  nakatta,
  potential,
  volitional,
  adverb;

  static const verbForms = [
    masu,
    masen,
    mashita,
    te,
    ta,
    nai,
    nakatta,
    potential,
    volitional,
  ];
  static const adjForms = [nai, ta, nakatta, te, adverb];

  String label(AppLocalizations l10n) => switch (this) {
    masu => l10n.conj_form_masu,
    masen => l10n.conj_form_masen,
    mashita => l10n.conj_form_mashita,
    te => l10n.conj_form_te,
    ta => l10n.conj_form_ta,
    nai => l10n.conj_form_nai,
    nakatta => l10n.conj_form_nakatta,
    potential => l10n.conj_form_potential,
    volitional => l10n.conj_form_volitional,
    adverb => l10n.conj_form_adverb,
  };
}

/// 1 dạng đã chia: chữ (kanji + kana) và cách đọc (toàn kana).
typedef Conjugated = ({String word, String reading});

/// Động từ / tính từ tiếng Nhật chia được, lấy từ từ vựng (`pos` = v / adj / na).
class Conjugable {
  const Conjugable({
    required this.word,
    required this.reading,
    required this.meaning,
    required this.wordClass,
  });

  final String word;
  final String reading;
  final String meaning;
  final WordClass wordClass;

  /// Khoá tiến độ "đã thuộc" / lịch ôn — riêng với từ vựng cùng chữ.
  String get key => 'ja:c:$word';

  bool get isVerb => wordClass.index <= WordClass.kuru.index;

  /// Các dạng chia có nghĩa với từ này (động từ không chủ ý thì bỏ khả năng / ý chí).
  List<ConjForm> get forms => isVerb
      ? [
          for (final f in ConjForm.verbForms)
            if (!(_nonVolitional.contains(word) &&
                (f == ConjForm.potential || f == ConjForm.volitional)))
              f,
        ]
      : ConjForm.adjForms;

  /// Từ vựng → [Conjugable]; `null` khi không phải động từ / tính từ.
  static Conjugable? fromWord(Word w) {
    final cls = switch (w.pos) {
      'v' => verbClass(w.word, w.reading),
      'adj' => WordClass.iAdj,
      'na' => WordClass.naAdj,
      _ => null,
    };
    if (cls == null) return null;
    return Conjugable(
      word: w.word,
      reading: w.reading,
      meaning: w.meaning,
      wordClass: cls,
    );
  }

  /// Nhóm động từ: する / 来る → nhóm 3; đuôi -iる / -eる → nhóm 2 (trừ ngoại lệ nhóm 1).
  static WordClass verbClass(String word, String reading) {
    if (reading.endsWith('する')) return WordClass.suru;
    if (reading == 'くる') return WordClass.kuru;
    if (reading.length >= 2 &&
        reading.endsWith('る') &&
        _ieRow.contains(reading[reading.length - 2]) &&
        !_godanRu.contains(word)) {
      return WordClass.ichidan;
    }
    return WordClass.godan;
  }

  /// Chia đúng theo [wordClass].
  Conjugated conjugate(ConjForm form) => _apply(wordClass, form);

  /// Câu trả lời hiển thị: chữ; 来る thêm cách đọc vì đọc khác nhau (来ない = こない).
  String label(Conjugated c) =>
      wordClass == WordClass.kuru ? '${c.word}（${c.reading}）' : c.word;

  /// Đáp án sai kiểu người học hay nhầm: chia theo nhóm khác / đổi âm sai.
  /// `null` khi không có lỗi hợp lý (hoặc trùng đáp án đúng).
  Conjugated? decoy(ConjForm form) {
    final right = conjugate(form);
    final wrong = switch (wordClass) {
      // 食べれる (bỏ ら) là văn nói vẫn dùng → không lấy làm đáp án sai.
      WordClass.ichidan when form == ConjForm.potential => null,
      WordClass.ichidan => _apply(WordClass.godan, form),
      WordClass.godan
          when verbClass(word, reading) == WordClass.godan &&
              reading.endsWith('る') &&
              _ieRow.contains(reading[reading.length - 2]) =>
        _apply(WordClass.ichidan, form),
      WordClass.godan => _godanSlip(form),
      WordClass.suru => _suruSlip(form),
      WordClass.kuru => _kuruSlip(form),
      WordClass.iAdj => _apply(WordClass.naAdj, form),
      WordClass.naAdj => _naAsI(form),
    };
    if (wrong == null || label(wrong) == label(right)) return null;
    return wrong;
  }

  // ─── Quy tắc ───────────────────────────────────────────────────────────

  Conjugated _apply(WordClass cls, ConjForm form) => switch (cls) {
    WordClass.godan => _godan(form),
    WordClass.ichidan => _replace(1, _ichidanEnding(form)),
    WordClass.suru => _replace(2, _suruEnding(form)),
    WordClass.kuru => _kuru(form),
    WordClass.iAdj => _iAdj(form),
    WordClass.naAdj => _append(_naEnding(form)),
  };

  /// Bỏ [drop] ký tự cuối (cả chữ lẫn cách đọc) rồi nối [ending].
  Conjugated _replace(int drop, String ending) => (
    word: word.substring(0, word.length - drop) + ending,
    reading: reading.substring(0, reading.length - drop) + ending,
  );

  Conjugated _append(String ending) =>
      (word: word + ending, reading: reading + ending);

  String get _last => reading[reading.length - 1];

  /// Đổi hàng nguyên âm của đuôi u: く → き / か / け / こ (う → わ ở hàng a).
  String _shift(int row) {
    final i = _uRow.indexOf(_last);
    if (row == 0 && _last == 'う') return 'わ';
    return _rows[row][i];
  }

  Conjugated _godan(ConjForm form) {
    if (word == 'ある' && (form == ConjForm.nai || form == ConjForm.nakatta)) {
      return (
        word: form == ConjForm.nai ? 'ない' : 'なかった',
        reading: form == ConjForm.nai ? 'ない' : 'なかった',
      );
    }
    final te = _teEnding();
    return _replace(1, switch (form) {
      ConjForm.masu => '${_shift(1)}ます',
      ConjForm.masen => '${_shift(1)}ません',
      ConjForm.mashita => '${_shift(1)}ました',
      ConjForm.te => te,
      ConjForm.ta => te.replaceFirst('て', 'た').replaceFirst('で', 'だ'),
      ConjForm.nai => '${_shift(0)}ない',
      ConjForm.nakatta => '${_shift(0)}なかった',
      ConjForm.potential => '${_shift(3)}る',
      ConjForm.volitional => '${_shift(4)}う',
      ConjForm.adverb => _last,
    });
  }

  /// Âm biến thể て của nhóm 1: う つ る → って, む ぶ ぬ → んで, く → いて, ぐ → いで, す → して.
  String _teEnding() {
    if (reading == 'いく' || word.endsWith('行く')) return 'って';
    return switch (_last) {
      'う' || 'つ' || 'る' => 'って',
      'む' || 'ぶ' || 'ぬ' => 'んで',
      'く' => 'いて',
      'ぐ' => 'いで',
      _ => 'して',
    };
  }

  static String _ichidanEnding(ConjForm form) => switch (form) {
    ConjForm.masu => 'ます',
    ConjForm.masen => 'ません',
    ConjForm.mashita => 'ました',
    ConjForm.te => 'て',
    ConjForm.ta => 'た',
    ConjForm.nai => 'ない',
    ConjForm.nakatta => 'なかった',
    ConjForm.potential => 'られる',
    ConjForm.volitional => 'よう',
    ConjForm.adverb => 'る',
  };

  static String _suruEnding(ConjForm form) => switch (form) {
    ConjForm.potential => 'できる',
    ConjForm.volitional => 'しよう',
    ConjForm.adverb => 'する',
    final f => 'し${_ichidanEnding(f)}',
  };

  Conjugated _kuru(ConjForm form) {
    final (stem, ending) = switch (form) {
      ConjForm.nai ||
      ConjForm.nakatta ||
      ConjForm.potential => ('こ', _ichidanEnding(form)),
      ConjForm.volitional => ('こ', 'よう'),
      ConjForm.adverb => ('く', 'る'),
      _ => ('き', _ichidanEnding(form)),
    };
    final kanji = word.startsWith('来');
    return (word: kanji ? '来$ending' : '$stem$ending', reading: '$stem$ending');
  }

  Conjugated _iAdj(ConjForm form) {
    // いい → よ〜 (よくない, よかった).
    final base = reading == 'いい'
        ? (word: 'よい', reading: 'よい')
        : (word: word, reading: reading);
    final ending = switch (form) {
      ConjForm.nai => 'くない',
      ConjForm.ta => 'かった',
      ConjForm.nakatta => 'くなかった',
      ConjForm.te => 'くて',
      ConjForm.adverb => 'く',
      _ => 'い',
    };
    return (
      word: base.word.substring(0, base.word.length - 1) + ending,
      reading: base.reading.substring(0, base.reading.length - 1) + ending,
    );
  }

  static String _naEnding(ConjForm form) => switch (form) {
    ConjForm.nai => 'じゃない',
    ConjForm.ta => 'だった',
    ConjForm.nakatta => 'じゃなかった',
    ConjForm.te => 'で',
    ConjForm.adverb => 'に',
    _ => 'だ',
  };

  // ─── Lỗi hay gặp (đáp án nhiễu) ─────────────────────────────────────────

  /// Nhóm 1: sai âm biến thể て/た, quên đổi う → わ, gắn thẳng ます vào thể từ điển…
  Conjugated? _godanSlip(ConjForm form) {
    final wrongTe = switch (_last) {
      _ when reading == 'いく' => 'いて',
      'く' || 'ぐ' => 'って',
      _ when _teEnding() == 'いて' => 'って',
      _ => 'いて',
    };
    return switch (form) {
      ConjForm.te => _replace(1, wrongTe),
      ConjForm.ta => _replace(1, wrongTe.replaceFirst('て', 'た')),
      ConjForm.masu => _append('ます'),
      ConjForm.masen => _append('ません'),
      ConjForm.mashita => _append('ました'),
      ConjForm.nai =>
        _last == 'う' ? _replace(1, 'あない') : _replace(1, '${_shift(1)}ない'),
      ConjForm.nakatta =>
        _last == 'う' ? _replace(1, 'あなかった') : _replace(1, '${_shift(1)}なかった'),
      ConjForm.potential => _replace(1, '${_shift(0)}れる'),
      ConjForm.volitional => _replace(1, '${_shift(1)}よう'),
      ConjForm.adverb => null,
    };
  }

  Conjugated? _suruSlip(ConjForm form) => switch (form) {
    ConjForm.potential => _replace(2, 'しれる'),
    ConjForm.adverb => null,
    ConjForm.volitional => _replace(2, 'すよう'),
    final f => _replace(1, _ichidanEnding(f)),
  };

  Conjugated? _kuruSlip(ConjForm form) {
    // Lẫn gốc き ↔ こ: きない, こます…
    final right = _kuru(form);
    final swapped = right.reading.startsWith('き')
        ? 'こ${right.reading.substring(1)}'
        : right.reading.startsWith('こ')
        ? 'き${right.reading.substring(1)}'
        : null;
    if (swapped == null) return null;
    return (word: right.word, reading: swapped);
  }

  /// Tính từ な chia như tính từ い (きれい → きれくない).
  Conjugated? _naAsI(ConjForm form) {
    final ending = switch (form) {
      ConjForm.nai => 'くない',
      ConjForm.ta => 'かった',
      ConjForm.nakatta => 'くなかった',
      ConjForm.te => 'くて',
      ConjForm.adverb => 'く',
      _ => null,
    };
    if (ending == null) return null;
    return reading.endsWith('い') ? _replace(1, ending) : _append(ending);
  }

  static const _uRow = 'うくぐすつぬぶむる';
  static const _rows = [
    'わかがさたなばまら',
    'いきぎしちにびみり',
    'うくぐすつぬぶむる',
    'えけげせてねべめれ',
    'おこごそとのぼもろ',
  ];
  static const _ieRow = 'いきぎしじちぢにひびぴみりえけげせぜてでねへべぺめれ';

  /// Đuôi -iる / -eる nhưng là nhóm 1.
  static const _godanRu = {
    '帰る',
    '入る',
    '走る',
    '知る',
    '切る',
    '要る',
    '減る',
    '滑る',
    '喋る',
    'しゃべる',
    '焦る',
    '蹴る',
    '握る',
    '限る',
    '参る',
    '照る',
    '散る',
    '茂る',
  };

  /// Động từ không chủ ý: không dùng thể khả năng / ý chí.
  static const _nonVolitional = {
    'ある',
    '分かる',
    '降る',
    '曇る',
    '晴れる',
    '生まれる',
    '足りる',
    '売れる',
    '壊れる',
    '治る',
    '似合う',
    '困る',
    '驚く',
    '吹く',
    '間に合う',
    '着く',
  };
}
