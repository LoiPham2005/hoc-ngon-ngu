import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/japanese/providers/strokes_provider.dart';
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
}
