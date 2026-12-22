import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/design/l10n/l10n_extensions.dart';
import 'package:lingua/design/theme/app_colors.dart';
import 'package:lingua/features/japanese/providers/strokes_provider.dart';
import 'package:lingua/features/japanese/widgets/writing_box.dart';
import 'package:lingua/features/practice/providers/quiz_session_notifier.dart';
import 'package:lingua/features/practice/quiz_page.dart';
import 'package:lingua/features/practice/widgets/quiz_result_view.dart';
import 'package:lingua/shared/base/app_ui.dart';
import 'package:lingua/shared/base/speak_button.dart';
import 'package:lingua/shared/states/async_view.dart';

/// Luyện viết Kana: hiện cách đọc (romaji) → tự viết chữ vào ô trống → "Xem đáp án"
/// hiện chữ mẫu (nét mờ đè lên chữ mình viết) → tự chấm Viết đúng / Viết sai → câu tiếp.
/// Dùng chung cách tạo bài của trắc nghiệm ([topic]: phần chữ / tự chọn chữ) và màn kết quả.
@RoutePage()
class KanaWritePage extends HookConsumerWidget {
  const KanaWritePage({required this.topic, super.key});

  final QuizTopic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(quizPoolProvider(topic));
    if (!data.hasValue) {
      return Scaffold(
        appBar: AppBar(),
        body: AsyncView<List<QuizItem>>(
          state: data,
          onRetry: () => ref.invalidate(quizPoolProvider(topic)),
          builder: (_, _) => const SizedBox.shrink(),
        ),
      );
    }
    final provider = quizSessionProvider(topic);
    final session = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    // Đã bấm "Xem đáp án" ở câu hiện tại (câu mới → ẩn lại).
    final revealed = useState(false);
    // Số lần bấm "Gợi ý": 1 = mẹo nhớ, từ lần 2 = thêm từng nét mẫu đúng thứ tự.
    final hints = useState(0);
    useEffect(() {
      revealed.value = false;
      hints.value = 0;
      return null;
    }, [session.index, session.questions]);

    if (session.isFinished) {
      return QuizResultView(
        session: session,
        onRetry: notifier.restart,
        onDone: () => context.router.maybePop(),
        onOpen: (item) => openQuizItem(context, item),
      );
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = context.colors;
    final item = session.current.item;
    final strokes = ref.watch(strokesProvider(item.char));

    // Nét cuối không gợi ý (lộ hết chữ = "Xem đáp án") → tối đa: mẹo nhớ + (số nét - 1).
    final maxHints = math.max(1, strokes.value?.length ?? 1);
    final mnemonic = hints.value > 0 ? item.mnemonic : null;

    void grade({required bool correct}) {
      notifier
        ..selfGrade(correct: correct)
        ..next();
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 20),
          child: RoundedProgress(
            session.index / session.questions.length,
            height: 10,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.quiz_progress(session.index + 1, session.questions.length),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              Text(l10n.write_ask, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              // Cách đọc (to) → xem đáp án thì hiện thêm chữ đúng + nút nghe.
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.answer,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (revealed.value) ...[
                    const SizedBox(width: 16),
                    Text(
                      item.char,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: colors.success,
                      ),
                    ),
                    SpeakButton(
                      item.speech,
                      language: item.module.speechLanguage,
                    ),
                  ],
                ],
              ),
              // Bảng chữ cần viết + gợi ý cho âm trùng cách đọc (ぢ = ち + ゛).
              Text(
                [
                  item.module.title(context),
                  ?_sameSoundHint[item.char],
                ].join(' · '),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Center(
                  child: AsyncView<List<Path>>(
                    state: strokes,
                    onRetry: () => ref.invalidate(strokesProvider(item.char)),
                    // Câu mới → ô trống mới; xem đáp án → chữ mẫu hiện đè lên nét đã viết.
                    builder: (context, paths) => PracticeBox(
                      key: ValueKey(session.index),
                      guide: revealed.value
                          ? paths
                          : paths.take(math.max(0, hints.value - 1)).toList(),
                      guideColor: colors.success.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                revealed.value
                    ? l10n.write_compare
                    : mnemonic == null
                    ? l10n.write_hint
                    : '💡 $mnemonic',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (!revealed.value)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: hints.value < maxHints
                            ? () => hints.value++
                            : null,
                        icon: const Icon(Icons.lightbulb_outline_rounded),
                        label: Text(l10n.write_giveHint(hints.value, maxHints)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => revealed.value = true,
                        icon: const Icon(Icons.visibility_rounded),
                        label: Text(l10n.write_reveal),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => grade(correct: false),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.error,
                        ),
                        icon: const Icon(Icons.close_rounded),
                        label: Text(l10n.write_wrong),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => grade(correct: true),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.success,
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: Text(l10n.write_right),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Âm trùng cách đọc: gợi ý chữ gốc để biết cần viết chữ nào.
const _sameSoundHint = {'ぢ': 'ち + ゛', 'づ': 'つ + ゛', 'ヂ': 'チ + ゛', 'ヅ': 'ツ + ゛'};
