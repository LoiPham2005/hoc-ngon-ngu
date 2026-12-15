import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/design/l10n/l10n_extensions.dart';
import 'package:lingua/design/theme/app_colors.dart';
import 'package:lingua/features/course/providers/learner_notifier.dart';
import 'package:lingua/features/japanese/widgets/writing_box.dart';
import 'package:lingua/modules/ads/ad_config.dart';
import 'package:lingua/modules/ads/widgets/native_ad_widget.dart';
import 'package:lingua/shared/base/app_ui.dart';
import 'package:lingua/shared/base/speak_button.dart';

/// Bố cục chung màn chi tiết Kana / Kanji:
/// thẻ chữ lớn + thông tin → nút "Đã thuộc" → thứ tự nét / tập viết → chữ trước / sau.
class DetailLayout extends ConsumerWidget {
  const DetailLayout({
    required this.title,
    required this.char,
    required this.color,
    required this.info,
    required this.chars,
    required this.onOpen,
    required this.speech,
    this.mnemonic,
    this.mnemonicEmoji,
    super.key,
  });

  final String title;
  final String char;
  final Color color;

  /// Thông tin bên phải chữ (cách đọc, nghĩa…).
  final Widget info;

  /// Các chữ cùng học phần (để chuyển trước / sau).
  final List<String> chars;
  final void Function(String char) onOpen;

  /// Nội dung đọc khi bấm 🔊 (Kana: chính chữ; Kanji: các âm On/Kun).
  final String speech;

  /// Mẹo nhớ hình dáng chữ (null = không hiện) + hình minh hoạ tuỳ chọn.
  final String? mnemonic;
  final String? mnemonicEmoji;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learned = ref.watch(
      learnerProvider.select((l) => l.learned.contains(char)),
    );
    final colors = context.colors;
    final l10n = context.l10n;
    final index = chars.indexOf(char);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      GlyphBadge(char, color: color, size: 92),
                      const SizedBox(width: 16),
                      Expanded(child: info),
                      SpeakButton(speech),
                    ],
                  ),
                ),
              ),
              if (mnemonic case final text?) ...[
                const SizedBox(height: 8),
                _MnemonicCard(text: text, emoji: mnemonicEmoji, color: color),
              ],
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () =>
                    ref.read(learnerProvider.notifier).toggleLearned(char),
                style: learned
                    ? FilledButton.styleFrom(
                        backgroundColor: colors.successSoft,
                        foregroundColor: colors.success,
                      )
                    : null,
                icon: Icon(
                  learned ? Icons.check_circle_rounded : Icons.add_task_rounded,
                ),
                label: Text(
                  learned ? l10n.detail_learned : l10n.detail_markLearned,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(child: WritingPanel(char: char)),
              if (chars.length > 1)
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: index > 0
                          ? () => onOpen(chars[index - 1])
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        '${index + 1} / ${chars.length}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: index >= 0 && index < chars.length - 1
                          ? () => onOpen(chars[index + 1])
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              // Nhỏ: bảng viết (Expanded) phía trên vẫn đủ chỗ.
              const NativeAdWidget(
                placement: NativePlacement.detail,
                size: NativeAdSize.small,
                padding: EdgeInsets.only(top: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thẻ "Mẹo nhớ" gọn (tối đa 2 dòng, không đẩy bảng tập viết): bấm → xem đầy đủ.
class _MnemonicCard extends StatelessWidget {
  const _MnemonicCard({required this.text, required this.color, this.emoji});

  final String text;
  final String? emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = emoji ?? '💡';
    return Card(
      margin: EdgeInsets.zero,
      color: color.withValues(alpha: 0.08),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$icon  ${context.l10n.detail_mnemonic}',
                    style: theme.textTheme.titleMedium?.copyWith(color: color),
                  ),
                  const SizedBox(height: 8),
                  Text(text, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
