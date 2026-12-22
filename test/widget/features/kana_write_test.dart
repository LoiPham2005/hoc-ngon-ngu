import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/japanese/providers/strokes_provider.dart';
import 'package:lingua/features/japanese/widgets/writing_box.dart';
import 'package:lingua/features/practice/kana_write_page.dart';
import 'package:lingua/features/practice/providers/quiz_session_notifier.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('luyện viết: hiện romaji → xem đáp án → tự chấm → kết quả', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const topic = QuizTopic(Module.hiragana, QuizMode.reading, chars: 'あか');
    await pumpApp(tester, const KanaWritePage(topic: topic), settle: false);
    await loadAsset(tester, (c) => c.read(strokeDataProvider.future));
    await tester.pumpAndSettle();

    for (var i = 0; i < 2; i++) {
      // Chỉ hiện cách đọc, chưa lộ chữ.
      expect(find.text('Xem đáp án'), findsOneWidget);
      final romaji = find.text('a').evaluate().isNotEmpty ? 'a' : 'ka';
      expect(find.text(romaji == 'a' ? 'あ' : 'か'), findsNothing);

      await tester.tap(find.text('Xem đáp án'));
      await tester.pumpAndSettle();
      expect(find.text(romaji == 'a' ? 'あ' : 'か'), findsOneWidget);

      await tester.tap(find.text(i == 0 ? 'Viết đúng' : 'Viết sai'));
      await tester.pumpAndSettle();
    }
    // Hết 2 chữ → màn kết quả: 1/2 đúng.
    expect(find.text('Xem đáp án'), findsNothing);
    final session = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(quizSessionProvider(topic));
    expect(session.isFinished, isTrue);
    expect(session.correctCount, 1);
    expect(session.mistakes, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('gợi ý: mẹo nhớ → từng nét, không lộ nét cuối; câu mới ẩn lại', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // き và ほ đều 4 nét.
    const topic = QuizTopic(Module.hiragana, QuizMode.reading, chars: 'きほ');
    await pumpApp(tester, const KanaWritePage(topic: topic), settle: false);
    await loadAsset(tester, (c) => c.read(strokeDataProvider.future));
    await tester.pumpAndSettle();
    int guides() =>
        tester.widget<PracticeBox>(find.byType(PracticeBox)).guide.length;

    expect(guides(), 0);
    expect(find.textContaining('💡'), findsNothing);
    for (var used = 0; used < 4; used++) {
      await tester.tap(find.text('Gợi ý $used/4'));
      await tester.pumpAndSettle();
      expect(find.textContaining('💡'), findsOneWidget);
      expect(guides(), used); // lần 1 chỉ mẹo nhớ, sau đó +1 nét
    }
    final button = find.ancestor(
      of: find.text('Gợi ý 4/4'),
      matching: find.bySubtype<OutlinedButton>(),
    );
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);

    await tester.tap(find.text('Xem đáp án'));
    await tester.pumpAndSettle();
    expect(guides(), 4);
    await tester.tap(find.text('Viết đúng'));
    await tester.pumpAndSettle();
    expect(find.text('Gợi ý 0/4'), findsOneWidget);
    expect(guides(), 0);
    expect(tester.takeException(), isNull);
  });
}
