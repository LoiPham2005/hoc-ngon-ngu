import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/design/l10n/l10n_extensions.dart';
import 'package:lingua/design/l10n/locale_notifier.dart';
import 'package:lingua/design/theme/app_colors.dart';
import 'package:lingua/design/theme/app_palette.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/course/providers/learner_notifier.dart';
import 'package:lingua/features/japanese/models/kana_model.dart';
import 'package:lingua/features/lessons/models/lesson_model.dart';
import 'package:lingua/features/lessons/providers/lesson_provider.dart';
import 'package:lingua/features/lessons/sentence_practice_page.dart';
import 'package:lingua/features/practice/providers/quiz_session_notifier.dart';
import 'package:lingua/modules/ads/ad_config.dart';
import 'package:lingua/modules/ads/widgets/native_ad_list.dart';
import 'package:lingua/routes/app_router.dart';
import 'package:lingua/shared/base/app_ui.dart';

/// Chọn bài luyện: từng học phần + Kana tổng hợp. Kanji hỏi theo Hán Việt hoặc nghĩa.
@RoutePage()
class PracticePage extends HookConsumerWidget {
  const PracticePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course =
        ref.watch(learnerProvider.select((l) => l.course)) ?? Course.ja;
    final vietnamese = ref.watch(localeProvider).languageCode == 'vi';
    // Hán Việt chỉ có nghĩa với người Việt → giao diện khác chỉ hỏi nghĩa.
    final kanjiMode = useState(QuizMode.hanViet);
    final mode = vietnamese ? kanjiMode.value : QuizMode.meaning;
    final l10n = context.l10n;
    final modules = course.modules;

    void start(QuizTopic topic) => context.router.push(QuizRoute(topic: topic));

    /// Bài Kana: hỏi luyện âm cơ bản / âm đục / cả hai / tự chọn chữ rồi mới vào bài.
    Future<void> startKana(
      String title,
      QuizTopic Function(KanaSet set, String? chars) topic, {
      required Color color,
      KanaScript? script,
      // Mặc định: trắc nghiệm. Luyện viết truyền màn viết.
      PageRouteInfo<void> Function(QuizTopic topic)? route,
    }) async {
      void start(QuizTopic t) =>
          context.router.push(route?.call(t) ?? QuizRoute(topic: t));
      final pick = await showKanaSetSheet(
        context,
        title: title,
        scripts: script == null ? KanaScript.values.length : 1,
      );
      if (pick == null || !context.mounted) return;
      if (pick case final KanaSet set) return start(topic(set, null));
      final chars = await context.router.push<String>(
        KanaPickerRoute(title: title, color: color, script: script),
      );
      if (chars != null && chars.isNotEmpty) start(topic(KanaSet.all, chars));
    }

    if (course != Course.ja) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.practice_title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            _Subtitle(l10n.practice_subtitle),
            const SizedBox(height: 16),
            _LessonTiles(course),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.practice_title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _Subtitle(l10n.practice_subtitle),
          const SizedBox(height: 16),
          SectionTitle(l10n.learn_alphabet),
          for (final m in modules.where((m) => m.isKana))
            _PracticeTile(
              glyph: m.glyph,
              color: m.color,
              title: m.title(context),
              onTap: () => startKana(
                m.title(context),
                (set, chars) =>
                    QuizTopic(m, QuizMode.reading, kanaSet: set, chars: chars),
                color: m.color,
                script: m == Module.hiragana
                    ? KanaScript.hiragana
                    : KanaScript.katakana,
              ),
            ),
          _PracticeTile(
            glyph: 'あア',
            color: AppPalette.kanjiN4,
            title: l10n.practice_kanaMix,
            subtitle: l10n.practice_kanaMix_desc,
            onTap: () => startKana(
              l10n.practice_kanaMix,
              (set, chars) => QuizTopic.kanaMix(kanaSet: set, chars: chars),
              color: AppPalette.kanjiN4,
            ),
          ),
          _PracticeTile(
            glyph: '✍️',
            color: AppPalette.hiragana,
            title: l10n.practice_write,
            subtitle: l10n.practice_write_desc,
            onTap: () async {
              final module = await _pickScript(context, l10n.write_pickScript);
              if (module == null || !context.mounted) return;
              final script = module == Module.hiragana
                  ? KanaScript.hiragana
                  : KanaScript.katakana;
              await startKana(
                l10n.practice_write,
                (set, chars) => QuizTopic(
                  module,
                  QuizMode.reading,
                  kanaSet: set,
                  chars: chars,
                ),
                color: module.color,
                script: script,
                route: (t) => KanaWriteRoute(topic: t),
              );
            },
          ),
          const SizedBox(height: 12),
          SectionTitle(l10n.learn_kanji),
          if (vietnamese) ...[
            Text(
              l10n.practice_quizType,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<QuizMode>(
              segments: [
                ButtonSegment(
                  value: QuizMode.hanViet,
                  label: Text(l10n.quiz_mode_hanViet),
                ),
                ButtonSegment(
                  value: QuizMode.meaning,
                  label: Text(l10n.quiz_mode_meaning),
                ),
              ],
              selected: {kanjiMode.value},
              onSelectionChanged: (s) => kanjiMode.value = s.first,
            ),
            const SizedBox(height: 12),
          ],
          for (final m in modules.where((m) => m.isKanji))
            _PracticeTile(
              glyph: m.glyph,
              color: m.color,
              title: m.title(context),
              onTap: () => start(QuizTopic(m, mode)),
            ),
          const SizedBox(height: 12),
          SectionTitle(l10n.learn_vocabulary),
          _LessonTiles(course),
        ],
      ),
    );
  }
}

/// Bài luyện dùng chung mọi khoá: từ vựng (nghĩa / nghe), câu giao tiếp, nghe – chép,
/// luyện nói, ngữ pháp — mỗi bài chọn chủ đề / bài trước.
class _LessonTiles extends ConsumerWidget {
  const _LessonTiles(this.course);

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;

    Future<void> start<T>(
      String title,
      List<Topic<T>> topics,
      QuizTopic Function(String? group) topic,
    ) async {
      final picked = await showTopicSheet(
        context,
        title: title,
        topics: [for (final t in topics) (t.id, '${t.emoji}  ${t.name(lang)}')],
      );
      if (picked != null && context.mounted) {
        await context.router.push(QuizRoute(topic: topic(picked.id)));
      }
    }

    final words = ref.watch(vocabTopicsProvider(course)).value ?? const [];
    final phrases = ref.watch(phraseTopicsProvider(course)).value ?? const [];
    final lessons = ref.watch(grammarLessonsProvider(course)).value ?? const [];
    final vocabulary = Module.lesson(course, LessonKind.vocabulary)!;
    final phraseModule = Module.lesson(course, LessonKind.phrases)!;

    Future<void> startSentences(SentenceMode mode, String title) async {
      final picked = await showTopicSheet(
        context,
        title: title,
        topics: [
          for (final t in phrases) (t.id, '${t.emoji}  ${t.name(lang)}'),
        ],
      );
      if (picked != null && context.mounted) {
        await context.router.push(
          SentencePracticeRoute(course: course, mode: mode, topicId: picked.id),
        );
      }
    }

    Future<void> startGrammar() async {
      final picked = await showTopicSheet(
        context,
        title: l10n.practice_grammar,
        topics: [
          for (final g in lessons) (g.id, '${g.emoji}  ${g.name(lang)}'),
        ],
      );
      if (picked != null && context.mounted) {
        await context.router.push(
          GrammarPracticeRoute(course: course, lessonId: picked.id),
        );
      }
    }

    final tiles = [
      (
        vocabulary,
        vocabulary.glyph,
        l10n.practice_vocabMeaning,
        l10n.practice_vocabMeaning_desc,
        () => start(
          l10n.practice_vocabMeaning,
          words,
          (g) => QuizTopic(vocabulary, QuizMode.meaning, group: g),
        ),
      ),
      (
        vocabulary,
        '🎧',
        l10n.practice_vocabListening,
        l10n.practice_vocabListening_desc,
        () => start(
          l10n.practice_vocabListening,
          words,
          (g) => QuizTopic(vocabulary, QuizMode.listening, group: g),
        ),
      ),
      (
        phraseModule,
        '💬',
        l10n.practice_phrases,
        l10n.practice_phrases_desc,
        () => start(
          l10n.practice_phrases,
          phrases,
          (g) => QuizTopic(phraseModule, QuizMode.meaning, group: g),
        ),
      ),
      (
        phraseModule,
        '✏️',
        l10n.practice_dictation,
        l10n.practice_dictation_desc,
        () => startSentences(SentenceMode.dictation, l10n.practice_dictation),
      ),
      (
        Module.lesson(course, LessonKind.dialogues)!,
        '🎤',
        l10n.practice_speaking,
        l10n.practice_speaking_desc,
        () => startSentences(SentenceMode.speaking, l10n.practice_speaking),
      ),
      (
        phraseModule,
        '🧩',
        l10n.practice_phraseOrder,
        l10n.practice_phraseOrder_desc,
        () async {
          final picked = await showTopicSheet(
            context,
            title: l10n.practice_phraseOrder,
            topics: [
              for (final t in phrases) (t.id, '${t.emoji}  ${t.name(lang)}'),
            ],
          );
          if (picked != null && context.mounted) {
            await context.router.push(
              PhraseOrderRoute(course: course, topicId: picked.id),
            );
          }
        },
      ),
      if (course == Course.ja) ...[
        (
          vocabulary,
          '⌨️',
          l10n.practice_typeWords,
          l10n.practice_typeWords_desc,
          () => start(
            l10n.practice_typeWords,
            words,
            (g) => QuizTopic(vocabulary, QuizMode.romaji, group: g),
          ),
        ),
        (
          phraseModule,
          '⌨️',
          l10n.practice_typePhrases,
          l10n.practice_typePhrases_desc,
          () => start(
            l10n.practice_typePhrases,
            phrases,
            (g) => QuizTopic(phraseModule, QuizMode.romaji, group: g),
          ),
        ),
        (
          Module.jaConjugation,
          Module.jaConjugation.glyph,
          l10n.practice_conjugation,
          l10n.practice_conjugation_desc,
          () => context.router.push(
            QuizRoute(
              topic: const QuizTopic(Module.jaConjugation, QuizMode.meaning),
            ),
          ),
        ),
      ],
      if (course == Course.en) ...[
        (
          Module.enIrregularVerbs,
          Module.enIrregularVerbs.glyph,
          l10n.practice_irregular,
          l10n.practice_irregular_desc,
          () => context.router.push(
            QuizRoute(
              topic: const QuizTopic(Module.enIrregularVerbs, QuizMode.meaning),
            ),
          ),
        ),
        (
          Module.enPronunciation,
          '👂',
          l10n.practice_pairs,
          l10n.practice_pairs_desc,
          () => context.router.push(MinimalPairQuizRoute()),
        ),
      ],
      (
        Module.lesson(course, LessonKind.grammar)!,
        '✍️',
        l10n.practice_grammar,
        l10n.practice_grammar_desc,
        startGrammar,
      ),
    ];

    return Column(
      children: withNativeAds([
        for (final (module, glyph, title, subtitle, onTap) in tiles)
          _PracticeTile(
            glyph: glyph,
            color: module.color,
            title: title,
            subtitle: subtitle,
            onTap: onTap,
          ),
      ], NativePlacement.list),
    );
  }
}

class _Subtitle extends StatelessWidget {
  const _Subtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.colors.textMuted),
  );
}

/// Bảng chọn chủ đề: "Tất cả chủ đề" (id = null) hoặc một chủ đề. Đóng bảng → null.
Future<({String? id})?> showTopicSheet(
  BuildContext context, {
  required String title,
  required List<(String id, String label)> topics,
}) {
  final l10n = context.l10n;
  return showModalBottomSheet<({String? id})>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          Text(
            l10n.practice_pickTopic,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => Navigator.of(context).pop((id: null)),
              leading: const Icon(Icons.shuffle_rounded),
              title: Text(l10n.practice_allTopics),
              trailing: Icon(
                Icons.play_circle_fill_rounded,
                color: context.colors.primary,
              ),
            ),
          ),
          for (final (id, label) in topics)
            ListTile(
              onTap: () => Navigator.of(context).pop((id: id)),
              title: Text(label),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
        ],
      ),
    ),
  );
}

class _PracticeTile extends StatelessWidget {
  const _PracticeTile({
    required this.glyph,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final String glyph;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: GlyphBadge(glyph, color: color, size: 46),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: Icon(Icons.play_circle_fill_rounded, color: color, size: 32),
      ),
    ),
  );
}

/// Chọn bảng chữ để luyện viết: Hiragana / Katakana.
Future<Module?> _pickScript(BuildContext context, String title) =>
    showModalBottomSheet<Module>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final m in const [Module.hiragana, Module.katakana])
                _PracticeTile(
                  glyph: m.glyph,
                  color: m.color,
                  title: m.title(context),
                  onTap: () => Navigator.of(context).pop(m),
                ),
            ],
          ),
        ),
      ),
    );

/// Lựa chọn "Tự chọn chữ" ở [showKanaSetSheet] (mở màn chọn từng chữ).
const kanaCustomPick = #custom;

/// Bảng chọn phần Kana (vuốt từ dưới lên). [scripts] = số bảng chữ (Kana tổng hợp = 2) để hiện số chữ.
/// Trả về [KanaSet], hoặc [kanaCustomPick] khi muốn tự chọn chữ.
Future<Object?> showKanaSetSheet(
  BuildContext context, {
  required String title,
  int scripts = 1,
}) {
  final l10n = context.l10n;
  int count(KanaSet set) =>
      KanaTable.of(KanaScript.hiragana, set).length * scripts;
  final options = [
    (KanaSet.basic, l10n.kana_basic, 'あ か さ'),
    (KanaSet.dakuten, l10n.kana_dakuten, 'が ざ ぱ'),
    (KanaSet.all, l10n.kanaSet_all, 'あ が ぱ'),
  ];
  return showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    // Máy nhỏ: 4 lựa chọn không vừa → cuộn được.
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            Text(
              l10n.practice_pickSet,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final (set, label, sample) in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => Navigator.of(context).pop(set),
                    title: Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      '$sample · ${l10n.practice_charCount(count(set))}',
                    ),
                    trailing: Icon(
                      Icons.play_circle_fill_rounded,
                      color: context.colors.primary,
                      size: 30,
                    ),
                  ),
                ),
              ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => Navigator.of(context).pop(kanaCustomPick),
                title: Text(
                  l10n.practice_customPick,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: Text(l10n.practice_customPick_desc),
                trailing: Icon(
                  Icons.checklist_rounded,
                  color: context.colors.primary,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
