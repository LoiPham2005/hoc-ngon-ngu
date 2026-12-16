import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/core/di/global_providers.dart';
import 'package:lingua/design/l10n/l10n_extensions.dart';
import 'package:lingua/design/theme/app_colors.dart';
import 'package:lingua/features/japanese/kana_table_page.dart';
import 'package:lingua/features/japanese/models/kana_model.dart';
import 'package:lingua/shared/base/app_ui.dart';

/// Tự chọn chữ Kana để luyện: bấm từng chữ hoặc chữ đầu hàng (chọn cả hàng).
/// Trả về các chữ đã chọn (nối liền, vd "あいう"); [script] = null → Kana tổng hợp:
/// hiện bảng Hiragana, chọn 1 ô = cả chữ Hiragana lẫn Katakana tương ứng.
/// Lần chọn gần nhất được nhớ lại (SharedPreferences) cho lần sau.
@RoutePage()
class KanaPickerPage extends HookConsumerWidget {
  const KanaPickerPage({
    required this.title,
    required this.color,
    this.script,
    super.key,
  });

  final String title;
  final Color color;
  final KanaScript? script;

  String get _prefsKey => 'kana_pick_${script?.name ?? 'mix'}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shown = script ?? KanaScript.hiragana;
    final prefs = ref.read(sharedPrefsProvider);
    final selected = useState<Set<String>>(
      (prefs.getString(_prefsKey) ?? '')
          .split('')
          .where((c) => c.isNotEmpty)
          .toSet(),
    );

    void toggle(Iterable<String> chars) {
      final all = chars.every(selected.value.contains);
      selected.value = all
          ? (selected.value.difference(chars.toSet()))
          : {...selected.value, ...chars};
    }

    final allChars = KanaTable.all(shown, withDakuten: true).map((k) => k.char);

    Widget row(KanaRow cells) {
      final chars = [for (final k in cells.nonNulls) k.char];
      final full = chars.every(selected.value.contains);
      return Row(
        children: [
          // Chữ đầu hàng: chọn / bỏ cả hàng.
          SizedBox(
            width: 44,
            child: IconButton(
              onPressed: () => toggle(chars),
              style: IconButton.styleFrom(
                backgroundColor: full ? color : color.withValues(alpha: 0.10),
                foregroundColor: full ? context.colors.onPrimary : color,
              ),
              icon: Text(
                cells.nonNulls.first.char,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          for (final kana in cells)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: kana == null
                    ? const SizedBox(height: 70)
                    : CharCell(
                        glyph: kana.char,
                        caption: kana.romaji,
                        learned: selected.value.contains(kana.char),
                        color: color,
                        onTap: () => toggle([kana.char]),
                      ),
              ),
            ),
        ],
      );
    }

    final count = selected.value.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => selected.value = count == allChars.length
                ? <String>{}
                : allChars.toSet(),
            child: Text(
              count == allChars.length ? l10n.kanaPick_none : l10n.kanaPick_all,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(l10n.kanaPick_hint, style: theme.textTheme.bodySmall),
          ),
          const SizedBox(height: 12),
          SectionTitle(l10n.kana_basic),
          for (final r in KanaTable.basic(shown)) row(r),
          const SizedBox(height: 16),
          SectionTitle(l10n.kana_dakuten),
          for (final r in KanaTable.dakuten(shown)) row(r),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: count == 0
                ? null
                : () {
                    final picked = selected.value.join();
                    prefs.setString(_prefsKey, picked);
                    // Kana tổng hợp: thêm chữ Katakana tương ứng.
                    final chars = script != null
                        ? picked
                        : [
                            for (final c in selected.value) ...[
                              c,
                              Kana(c, '', KanaScript.hiragana).counterpart.char,
                            ],
                          ].join();
                    context.router.maybePop(chars);
                  },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              l10n.kanaPick_start(script == null ? count * 2 : count),
            ),
          ),
        ),
      ),
    );
  }
}
