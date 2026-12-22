import 'dart:math';
import 'dart:ui';

import 'package:lingua/core/di/global_providers.dart';
import 'package:lingua/core/services/sound_service.dart';
import 'package:lingua/design/l10n/locale_notifier.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/course/providers/learner_notifier.dart';
import 'package:lingua/features/course/providers/learning_events.dart';
import 'package:lingua/features/japanese/models/kana_mnemonic.dart';
import 'package:lingua/features/japanese/models/kana_model.dart';
import 'package:lingua/features/japanese/providers/conjugation_provider.dart';
import 'package:lingua/features/japanese/providers/kanji_provider.dart';
import 'package:lingua/features/lessons/providers/lesson_provider.dart';
import 'package:lingua/features/practice/models/kana_romaji.dart';
import 'package:lingua/features/practice/models/typed_answer.dart';
import 'package:lingua/gen/l10n/app_localizations.dart';
import 'package:lingua/modules/analytics/analytics_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'quiz_session_notifier.g.dart';

/// Hỏi gì về chữ / từ / câu.
enum QuizMode {
  /// Kana: chữ → cách đọc.
  reading,

  /// Kanji: chữ → âm Hán Việt.
  hanViet,

  /// Chữ / từ / câu → nghĩa.
  meaning,

  /// Nghe đọc → chọn từ đúng (không hiện chữ).
  listening,

  /// Từ / câu Tiếng Nhật viết bằng kana → gõ romaji cả từ / cả câu (không có trắc nghiệm).
  romaji,
}

/// Chủ đề bài luyện: 1 học phần (hoặc Kana tổng hợp khi [module] = null).
class QuizTopic {
  const QuizTopic(
    this.module,
    this.mode, {
    this.kanaSet = KanaSet.all,
    this.group,
    this.chars,
  }) : review = null;

  /// Hiragana + Katakana.
  const QuizTopic.kanaMix({this.kanaSet = KanaSet.all, this.chars})
    : module = null,
      mode = QuizMode.reading,
      group = null,
      review = null;

  /// Ôn tập: các mục tới hạn ôn của [review] (lặp lại ngắt quãng).
  const QuizTopic.review(Course this.review)
    : module = null,
      mode = QuizMode.meaning,
      kanaSet = KanaSet.all,
      group = null,
      chars = null;

  final Module? module;
  final QuizMode mode;

  /// Bài Kana: luyện âm cơ bản / âm đục / cả hai.
  final KanaSet kanaSet;

  /// Bài Tiếng Anh: chỉ 1 chủ đề / tình huống (`null` = tất cả).
  final String? group;

  /// Khác `null` = bài ôn tập của khoá học này.
  final Course? review;

  /// Bài Kana tự chọn chữ: các chữ được hỏi, nối liền (vd "あいうか"); `null` = theo [kanaSet].
  /// Để chuỗi (không phải Set) cho `==` của provider family đơn giản.
  final String? chars;

  Set<String>? get charSet => chars?.split('').toSet();

  /// Bài cho phép tự gõ đáp án: đọc Kana (romaji) / âm Hán Việt của Kanji.
  /// Nghĩa có nhiều cách diễn đạt → chỉ trắc nghiệm.
  bool get canType =>
      review == null && (mode == QuizMode.reading || mode == QuizMode.hanViet);

  /// Bài chỉ có gõ (gõ cả từ / cả câu) — không đổi sang trắc nghiệm được.
  bool get typeOnly => mode == QuizMode.romaji;

  /// Bài "Ôn nhanh 10 câu" của học phần (Trang chủ, phím tắt icon app).
  /// Học phần không tự hỏi được (âm IPA, ngữ pháp, hội thoại) → ôn từ vựng của khoá.
  static QuizTopic quickReview(Module module) => switch (module) {
    Module.hiragana || Module.katakana => QuizTopic(module, QuizMode.reading),
    Module.enPronunciation => const QuizTopic(
      Module.enVocabulary,
      QuizMode.meaning,
    ),
    _
        when module.lessonKind == LessonKind.grammar ||
            module.lessonKind == LessonKind.dialogues =>
      QuizTopic(
        Module.lesson(module.course, LessonKind.vocabulary),
        QuizMode.meaning,
      ),
    _ => QuizTopic(module, QuizMode.meaning),
  };

  @override
  bool operator ==(Object other) =>
      other is QuizTopic &&
      other.module == module &&
      other.mode == mode &&
      other.kanaSet == kanaSet &&
      other.group == group &&
      other.review == review &&
      other.chars == chars;

  @override
  int get hashCode => Object.hash(module, mode, kanaSet, group, review, chars);
}

/// 1 mục trong bài: [char] = chữ / từ / câu hỏi, [answer] = đáp án đúng.
/// [group] = nhóm đáp án nhiễu (cùng bảng chữ / cùng chủ đề) — đáp án sai luôn cùng nhóm.
class QuizItem {
  const QuizItem({
    required this.char,
    required this.key,
    required this.answer,
    required this.group,
    required this.module,
    required this.speech,
    this.prompt,
    this.hint,
    this.mnemonic,
    this.decoy,
  });

  final String char;

  /// Chữ hiện ở câu hỏi khi khác [char] (gõ romaji: 家族 hiện かぞく).
  final String? prompt;

  /// Khoá tiến độ / lịch ôn (giống khoá "đã thuộc").
  final String key;
  final String answer;
  final String group;

  /// Học phần chứa mục này (để mở màn chi tiết, chọn giọng đọc).
  final Module module;

  /// Nội dung đọc phát âm (Kana: chữ; Kanji: âm On/Kun; Tiếng Anh: từ / câu).
  final String speech;

  /// Dòng phụ dưới câu hỏi: cách đọc kana của từ / câu Tiếng Nhật.
  final String? hint;

  /// Mẹo nhớ (Kana / Kanji) — hiện khi trả lời sai.
  final String? mnemonic;

  /// Đáp án sai "kiểu người học hay nhầm" (chia động từ: 食べって) — luôn có trong 4 đáp án.
  final String? decoy;

  /// Cùng chữ nhưng khác đáp án = mục khác (chia động từ: 食べる → 食べて / 食べた).
  @override
  bool operator ==(Object other) =>
      other is QuizItem &&
      other.char == char &&
      other.module == module &&
      other.answer == answer;

  @override
  int get hashCode => Object.hash(char, module, answer);
}

class QuizQuestion {
  const QuizQuestion(this.item, this.options);

  final QuizItem item;

  /// 4 đáp án A–D, có [item], nhãn (`answer`) không trùng nhau.
  final List<QuizItem> options;
}

class QuizSession {
  const QuizSession({
    required this.questions,
    this.index = 0,
    this.picks = const [],
    this.isFinished = false,
  });

  final List<QuizQuestion> questions;
  final int index;

  /// Đáp án đã chọn của các câu đã trả lời (theo thứ tự).
  final List<QuizItem> picks;

  QuizQuestion get current => questions[index];
  bool get isAnswered => picks.length > index;
  QuizItem? get picked => isAnswered ? picks[index] : null;
  bool get isLast => index == questions.length - 1;

  /// Đã bấm "Xem kết quả" ở câu cuối.
  final bool isFinished;
  int get correctCount => [
    for (var i = 0; i < picks.length; i++) picks[i] == questions[i].item,
  ].where((ok) => ok).length;

  /// Các câu trả lời sai (để ôn lại ở màn kết quả).
  List<QuizItem> get mistakes => [
    for (var i = 0; i < picks.length; i++)
      if (picks[i] != questions[i].item) questions[i].item,
  ];
}

/// Mọi mục có thể hỏi của [topic] (tải dữ liệu cần thiết: Kanji / từ vựng / câu).
/// Bài ôn tập: mọi mục của khoá học — phiên bài chỉ lấy câu hỏi từ các mục tới hạn ôn.
@riverpod
Future<List<QuizItem>> quizPool(Ref ref, QuizTopic topic) async {
  final language = ref.watch(localeProvider).languageCode;

  List<QuizItem> kana(List<KanaScript> scripts, KanaSet set) => [
    for (final s in scripts)
      for (final k in KanaTable.of(s, set))
        QuizItem(
          char: k.char,
          key: k.char,
          answer: k.romaji,
          group: k.script.name,
          module: s == KanaScript.hiragana ? Module.hiragana : Module.katakana,
          speech: k.char,
          mnemonic: KanaMnemonic.of(k)?.textFor(language),
        ),
  ];

  Future<List<QuizItem>> kanji(Module m, QuizMode mode) async => [
    for (final k in await ref.watch(kanjiListProvider.future))
      if (k.level == m.kanjiLevel)
        QuizItem(
          char: k.char,
          key: k.char,
          answer: mode == QuizMode.hanViet ? k.hanViet : k.meaningFor(language),
          group: m.name,
          module: m,
          speech: k.speech,
          mnemonic: k.mnemonicFor(language),
        ),
  ];

  Future<List<QuizItem>> words(
    Course course,
    QuizMode mode,
    String? group,
  ) async => [
    for (final t in await ref.watch(vocabTopicsProvider(course).future))
      if (group == null || group == t.id)
        for (final w in t.items)
          QuizItem(
            char: w.word,
            key: w.key,
            prompt: mode == QuizMode.romaji ? w.reading : null,
            answer: switch (mode) {
              QuizMode.listening => w.word,
              QuizMode.romaji => KanaRomaji.of(w.reading),
              _ => w.meaning,
            },
            group: t.id,
            module: Module.lesson(course, LessonKind.vocabulary)!,
            speech: w.word,
            hint: switch (mode) {
              QuizMode.romaji when w.word == w.reading => w.meaning,
              QuizMode.romaji => '${w.word} · ${w.meaning}',
              QuizMode.listening => null,
              _ => course == Course.en ? null : w.readingLabel,
            },
          ),
  ];

  Future<List<QuizItem>> phrases(
    Course course,
    String? group, [
    QuizMode mode = QuizMode.meaning,
  ]) async => [
    for (final t in await ref.watch(phraseTopicsProvider(course).future))
      if (group == null || group == t.id)
        for (final p in t.items)
          QuizItem(
            char: p.text,
            key: p.key,
            prompt: mode == QuizMode.romaji ? p.reading : null,
            answer: mode == QuizMode.romaji
                ? KanaRomaji.of(p.reading!)
                : p.meaning,
            group: t.id,
            module: Module.lesson(course, LessonKind.phrases)!,
            speech: p.text,
            hint: mode == QuizMode.romaji ? p.meaning : p.reading,
          ),
  ];

  Future<List<QuizItem>> irregularVerbs() async => [
    for (final v in await ref.watch(irregularVerbsProvider.future))
      QuizItem(
        char: v.base,
        key: v.key,
        answer: '${v.past} – ${v.participle}',
        // Đáp án nhiễu cùng nhóm hình thái → phải nhớ thật, không đoán theo dạng.
        group: v.pattern,
        module: Module.enIrregularVerbs,
        speech: v.speech,
        hint: v.meaning,
      ),
  ];

  Future<List<QuizItem>> conjugations() async {
    final l10n = lookupAppLocalizations(Locale(language));
    return [
      for (final c in await ref.watch(conjugablesProvider.future))
        for (final f in c.forms)
          QuizItem(
            char: c.word,
            key: c.key,
            answer: c.label(c.conjugate(f)),
            // Đáp án nhiễu = dạng khác của chính từ này (phải biết dạng nào là dạng nào).
            group: c.key,
            module: Module.jaConjugation,
            speech: c.conjugate(f).reading,
            hint: c.word == c.reading
                ? '→ ${f.label(l10n)}'
                : '${c.reading} → ${f.label(l10n)}',
            decoy: switch (c.decoy(f)) {
              final d? => c.label(d),
              null => null,
            },
          ),
    ];
  }

  final kanaSet = topic.chars == null ? topic.kanaSet : KanaSet.all;

  if (topic.review case final course?) {
    return switch (course) {
      Course.ja => [
        ...kana(KanaScript.values, KanaSet.all),
        for (final m in course.modules.where((m) => m.isKanji))
          ...await kanji(
            m,
            language == 'vi' ? QuizMode.hanViet : QuizMode.meaning,
          ),
        ...await words(course, QuizMode.meaning, null),
        ...await phrases(course, null),
        ...await conjugations(),
      ],
      _ => [
        ...await words(course, QuizMode.meaning, null),
        ...await phrases(course, null),
        if (course == Course.en) ...await irregularVerbs(),
      ],
    };
  }

  return switch (topic.module) {
    // Tự chọn chữ: lấy cả bảng để đủ đáp án nhiễu; câu hỏi lọc theo chữ đã chọn.
    null => kana(KanaScript.values, kanaSet),
    Module.hiragana => kana([KanaScript.hiragana], kanaSet),
    Module.katakana => kana([KanaScript.katakana], kanaSet),
    Module.enPronunciation => await words(Course.en, topic.mode, topic.group),
    Module.enIrregularVerbs => await irregularVerbs(),
    Module.jaConjugation => await conjugations(),
    final Module m when m.lessonKind == LessonKind.vocabulary => await words(
      m.course,
      topic.mode,
      topic.group,
    ),
    final Module m when m.lessonKind == LessonKind.phrases => await phrases(
      m.course,
      topic.group,
      topic.mode,
    ),
    final Module m => await kanji(m, topic.mode),
  };
}

/// Bài luyện: tự gõ đáp án (`true`) thay vì chọn A–D — nhớ cho lần sau.
@Riverpod(keepAlive: true)
class QuizTyping extends _$QuizTyping {
  static const _key = 'quiz_typing';

  @override
  bool build() => ref.read(sharedPrefsProvider).getBool(_key) ?? false;

  void toggle() {
    state = !state;
    ref.read(sharedPrefsProvider).setBool(_key, state);
  }
}

/// 1 bài luyện [length] câu. Chỉ tạo sau khi [quizPoolProvider] đã tải xong (trang chờ bằng AsyncView).
@riverpod
class QuizSessionNotifier extends _$QuizSessionNotifier {
  static const length = 10;
  final _random = Random();

  @override
  QuizSession build(QuizTopic topic) => _newSession();

  void answer(QuizItem option) {
    if (state.isAnswered) return;
    final ok = option == state.current.item;
    state = QuizSession(
      questions: state.questions,
      index: state.index,
      picks: [...state.picks, option],
    );
    ref
        .read(learnerProvider.notifier)
        .recordAnswer(correct: ok, key: state.current.item.key);
    ref.read(soundServiceProvider).answer(correct: ok);
  }

  /// Trả lời bằng cách gõ: đúng → như chọn đáp án đúng; sai → ghi lại chữ đã gõ.
  void answerTyped(String text) {
    if (state.isAnswered) return;
    final item = state.current.item;
    final ok = switch (topic.mode) {
      QuizMode.hanViet => TypedAnswer.hanViet(item.answer, text),
      QuizMode.romaji => KanaRomaji.matches(item.prompt!, text),
      _ => TypedAnswer.romaji(item.answer, text),
    };
    final typed = text.trim();
    answer(
      ok
          ? item
          : QuizItem(
              char: item.char,
              key: item.key,
              answer: typed.isEmpty ? '…' : typed,
              group: item.group,
              module: item.module,
              speech: item.speech,
            ),
    );
  }

  /// Luyện viết: người học tự so chữ mình viết với đáp án rồi tự chấm.
  void selfGrade({required bool correct}) {
    if (state.isAnswered) return;
    final item = state.current.item;
    answer(
      correct
          ? item
          : QuizItem(
              char: item.char,
              key: item.key,
              answer: '✗',
              group: item.group,
              module: item.module,
              speech: item.speech,
            ),
    );
  }

  /// Câu tiếp theo; ở câu cuối → kết thúc bài (màn kết quả).
  void next() {
    if (!state.isAnswered) return;
    if (state.isLast) {
      ref.read(soundServiceProvider).play(Sfx.complete);
      ref
          .read(analyticsServiceProvider)
          .practiceCompleted(
            topic.review != null ? 'review' : 'quiz',
            topic: [
              ?topic.module?.name,
              ?topic.review?.name,
              topic.mode.name,
            ].join('.'),
            total: state.questions.length,
            correct: state.correctCount,
          );
    }
    state = QuizSession(
      questions: state.questions,
      index: state.isLast ? state.index : state.index + 1,
      picks: state.picks,
      isFinished: state.isLast,
    );
  }

  void restart() => state = _newSession();

  QuizSession _newSession() {
    final pool = ref.read(quizPoolProvider(topic)).requireValue;
    // Ôn tập: chỉ hỏi mục tới hạn (có thể ít hơn [length], hoặc 0 khi đã ôn hết).
    final candidates = switch (topic.review) {
      final course? => () {
        final due = ref.read(learnerProvider.notifier).dueKeys(course).toSet();
        return pool.where((i) => due.contains(i.key)).toList();
      }(),
      null => pool.toList(),
    };
    // Tự chọn chữ: hỏi mỗi chữ đã chọn đúng 1 lần.
    final picked = topic.charSet;
    final chosen = picked == null
        ? (candidates..shuffle(_random)).take(length).toList()
        : (candidates.where((i) => picked.contains(i.char)).toList()
            ..shuffle(_random));
    return QuizSession(
      questions: [
        for (final item in chosen)
          QuizQuestion(item, _options(item, pool, picked)),
      ],
    );
  }

  /// [picked] = chữ tự chọn: đáp án nhiễu ưu tiên lấy trong các chữ đó (dễ nhầm nhau).
  List<QuizItem> _options(
    QuizItem item,
    List<QuizItem> pool, [
    Set<String>? picked,
  ]) {
    final seen = {item.answer};
    final decoy = switch (item.decoy) {
      final d? when seen.add(d) => [
        QuizItem(
          char: item.char,
          key: item.key,
          answer: d,
          group: item.group,
          module: item.module,
          speech: item.speech,
        ),
      ],
      _ => const <QuizItem>[],
    };
    List<QuizItem> shuffled(bool Function(QuizItem o) test) =>
        pool.where(test).toList()..shuffle(_random);
    // Ưu tiên đáp án nhiễu cùng nhóm; nhóm quá nhỏ (vd ABA chỉ 3 động từ) → lấy thêm cùng học phần.
    final others = [
      for (final o in [
        if (picked != null)
          ...shuffled((o) => picked.contains(o.char) && o.group == item.group),
        ...shuffled((o) => o.group == item.group && o.module == item.module),
        ...shuffled((o) => o.group != item.group && o.module == item.module),
      ])
        if (seen.add(o.answer)) o,
    ].take(3 - decoy.length);
    return [item, ...decoy, ...others]..shuffle(_random);
  }
}
