import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/design/l10n/l10n_extensions.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/japanese/models/conjugation.dart';
import 'package:lingua/features/japanese/providers/conjugation_provider.dart';
import 'package:lingua/features/lessons/widgets/lesson_widgets.dart';
import 'package:lingua/features/practice/providers/quiz_session_notifier.dart';
import 'package:lingua/modules/ads/ad_config.dart';
import 'package:lingua/modules/ads/widgets/native_ad_list.dart';
import 'package:lingua/routes/app_router.dart';
import 'package:lingua/shared/base/app_ui.dart';
import 'package:lingua/shared/base/speak_button.dart';
import 'package:lingua/shared/states/async_view.dart';

/// Nhóm lọc ở màn chia: động từ / tính từ い / tính từ な.
enum _Filter { verbs, iAdj, naAdj }

/// Bảng chia động từ (ます, て, た, ない, khả năng, ý chí) và tính từ い / な.
/// Bấm 1 từ → bảng mọi dạng; [focus] = mở sẵn bảng của từ đó (từ quiz "Xem chi tiết").
@RoutePage()
class ConjugationPage extends HookConsumerWidget {
  const ConjugationPage({this.focus, super.key});

  final String? focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(conjugablesProvider);
    final filter = useState<_Filter?>(null);
    const module = Module.jaConjugation;

    // Mở từ quiz: hiện bảng của từ vừa hỏi (1 lần, khi dữ liệu đã có).
    final opened = useRef(false);
    useEffect(() {
      final words = state.value;
      if (focus == null || words == null || opened.value) return null;
      opened.value = true;
      final word = words.where((c) => c.word == focus).firstOrNull;
      if (word != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) showConjugationSheet(context, word);
        });
      }
      return null;
    }, [state.value]);

    return Scaffold(
      appBar: AppBar(title: Text(module.title(context))),
      body: AsyncView<List<Conjugable>>(
        state: state,
        onRetry: () => ref.invalidate(conjugablesProvider),
        builder: (context, words) {
          final shown = [
            for (final c in words)
              if (switch (filter.value) {
                null => true,
                _Filter.verbs => c.isVerb,
                _Filter.iAdj => c.wordClass == WordClass.iAdj,
                _Filter.naAdj => c.wordClass == WordClass.naAdj,
              })
                c,
          ];
          final learned = learnedCount(ref, words.map((c) => c.key));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              RoundedProgress(learned / words.length, color: module.color),
              const SizedBox(height: 6),
              Text(
                l10n.learn_progress(learned, words.length),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.irregular_all),
                    selected: filter.value == null,
                    onSelected: (_) => filter.value = null,
                  ),
                  for (final f in _Filter.values)
                    ChoiceChip(
                      label: Text(switch (f) {
                        _Filter.verbs => l10n.conj_verbs,
                        _Filter.iAdj => l10n.conj_class_iAdj,
                        _Filter.naAdj => l10n.conj_class_naAdj,
                      }),
                      selected: filter.value == f,
                      onSelected: (_) => filter.value = f,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ...withNativeAds([
                for (final c in shown)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      onTap: () => showConjugationSheet(context, c),
                      contentPadding: const EdgeInsets.fromLTRB(4, 2, 8, 2),
                      leading: LearnedToggle(c.key),
                      title: Text(
                        c.word == c.reading
                            ? c.word
                            : '${c.word} · ${c.reading}',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(c.meaning),
                      trailing: Tag(c.wordClass.label(l10n)),
                    ),
                  ),
              ], NativePlacement.list),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () => context.router.push(
              QuizRoute(topic: const QuizTopic(module, QuizMode.meaning)),
            ),
            icon: const Icon(Icons.quiz_rounded),
            label: Text(l10n.practice_conjugation_desc),
          ),
        ),
      ),
    );
  }
}

/// Bảng mọi dạng chia của [c]: tên dạng · chữ · cách đọc (nếu khác) · nghe.
void showConjugationSheet(BuildContext context, Conjugable c) {
  final l10n = context.l10n;
  final theme = Theme.of(context);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: [
            Row(
              children: [
                Tag(c.wordClass.label(l10n)),
                const Spacer(),
                SpeakButton(c.reading, language: Course.ja.speechLanguage),
              ],
            ),
            const SizedBox(height: 8),
            Text(c.word, style: theme.textTheme.headlineMedium),
            if (c.word != c.reading)
              Text(c.reading, style: theme.textTheme.titleSmall),
            Text(c.meaning, style: theme.textTheme.bodyMedium),
            const Divider(height: 24),
            for (final f in c.forms)
              _FormRow(label: f.label(l10n), value: c.conjugate(f)),
          ],
        ),
      ),
    ),
  );
}

class _FormRow extends StatelessWidget {
  const _FormRow({required this.label, required this.value});

  final String label;
  final Conjugated value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value.word, style: theme.textTheme.titleMedium),
                if (value.word != value.reading)
                  Text(value.reading, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          SpeakButton(value.reading, language: Course.ja.speechLanguage),
        ],
      ),
    );
  }
}
