import 'package:flutter_test/flutter_test.dart';
import 'package:lingua/features/practice/models/typed_answer.dart';

void main() {
  test('romaji: không phân biệt hoa thường, chấp nhận kiểu viết khác', () {
    expect(TypedAnswer.romaji('ka', ' KA '), isTrue);
    expect(TypedAnswer.romaji('shi', 'si'), isTrue);
    expect(TypedAnswer.romaji('tsu', 'tu'), isTrue);
    expect(TypedAnswer.romaji('fu', 'hu'), isTrue);
    expect(TypedAnswer.romaji('ji', 'zi'), isTrue);
    expect(TypedAnswer.romaji('n', 'nn'), isTrue);
    expect(TypedAnswer.romaji('ka', 'ga'), isFalse);
    expect(TypedAnswer.romaji('ka', ''), isFalse);
  });

  test('Hán Việt: 1 trong các âm, đúng dấu, 2 kiểu đặt dấu', () {
    expect(TypedAnswer.hanViet('Nhật', 'nhật'), isTrue);
    expect(TypedAnswer.hanViet('Nhật', 'Nhất'), isFalse);
    expect(TypedAnswer.hanViet('Nhật', 'nhat'), isFalse);
    expect(TypedAnswer.hanViet('Lạc / Nhạc', 'nhạc'), isTrue);
    expect(TypedAnswer.hanViet('Hoà', 'hòa'), isTrue);
    expect(TypedAnswer.hanViet('Thuỷ', 'thủy'), isTrue);
    expect(TypedAnswer.hanViet('—', '-'), isTrue);
  });
}
