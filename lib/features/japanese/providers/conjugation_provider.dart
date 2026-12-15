import 'package:lingua/features/course/models/course_model.dart';
import 'package:lingua/features/japanese/models/conjugation.dart';
import 'package:lingua/features/lessons/providers/lesson_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'conjugation_provider.g.dart';

/// Động từ + tính từ い / な trong từ vựng Tiếng Nhật (bỏ trùng chữ), theo thứ tự chủ đề.
@Riverpod(keepAlive: true)
Future<List<Conjugable>> conjugables(Ref ref) async {
  final seen = <String>{};
  return [
    for (final t in await ref.watch(vocabTopicsProvider(Course.ja).future))
      for (final w in t.items)
        if (Conjugable.fromWord(w) case final c? when seen.add(c.word)) c,
  ];
}
