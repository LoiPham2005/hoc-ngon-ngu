import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/japanese/providers/kanji_provider.dart';
import 'package:lingua/features/practice/providers/quiz_session_notifier.dart';
import 'package:lingua/features/practice/quiz_page.dart';

import '../../helpers/pump_app.dart';

/// Đang làm dở → bấm ✕ → "Dừng" phải thoát được khỏi bài.
void main() {
  testWidgets('đã trả lời 1 câu → ✕ → Dừng → thoát bài', (tester) async {
    const topic = QuizTopic(Module.hiragana, QuizMode.reading);
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const QuizPage(topic: topic),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      settle: false,
    );
    await loadAsset(tester, (c) => c.read(kanjiListProvider.future));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('A').first); // trả lời 1 câu
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Dừng bài luyện?'), findsOneWidget);

    await tester.tap(find.text('Dừng'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizPage), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('bật tự gõ → gõ đáp án + Enter → chấm → Enter sang câu tiếp', (
    tester,
  ) async {
    const topic = QuizTopic(Module.hiragana, QuizMode.reading);
    await pumpApp(tester, const QuizPage(topic: topic), settle: false);
    await loadAsset(tester, (c) => c.read(kanjiListProvider.future));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.keyboard_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('A'), findsNothing);

    // Đọc chữ đang hỏi từ màn hình → gõ đúng cách đọc.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuizPage)),
    );
    final item = container.read(quizSessionProvider(topic)).current.item;
    await tester.enterText(find.byType(TextField), item.answer);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(container.read(quizSessionProvider(topic)).index, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gõ cả câu: chỉ có ô gõ, máy nhỏ + bàn phím mở không tràn', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);
    const topic = QuizTopic(Module.jaPhrases, QuizMode.romaji);
    await pumpApp(tester, const QuizPage(topic: topic), settle: false);
    await loadAsset(tester, (c) => c.read(quizPoolProvider(topic).future));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.list_alt_rounded), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuizPage)),
    );
    QuizSession session() => container.read(quizSessionProvider(topic));
    for (final right in [true, false]) {
      final item = session().current.item;
      expect(find.text(item.prompt!), findsOneWidget);
      expect(find.text(item.answer), findsNothing);
      await tester.enterText(
        find.byType(TextField),
        right ? item.answer.replaceAll(' ', '') : 'xyz',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(session().picked == item, right);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }
    expect(session().correctCount, 1);
    expect(tester.takeException(), isNull);
  });
}
