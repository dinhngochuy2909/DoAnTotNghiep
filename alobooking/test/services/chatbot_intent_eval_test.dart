// Đo phần hiểu câu hỏi của trợ lý khi không dùng Gemini, trên bộ câu hỏi test/data/chatbot_questions.json.
// Một câu chỉ tính đúng khi MỌI trường (môn, khu vực, giờ, ngày, giá, chủ đề, tiện ích, cách sắp xếp) đều đúng.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/services/ai/rag_service.dart';

Map<String, dynamic> _venue(int id, String name, String type, String district) => {
      'name': 'projects/p/databases/(default)/documents/venues/$id',
      'fields': {
        'id': {'integerValue': '$id'},
        'name': {'stringValue': name},
        'type': {'stringValue': type},
        'district': {'stringValue': district},
        'price': {'stringValue': '80k - 120k/h'},
      },
    };

/// Các trường của [intent] khác với đáp án [expected] (rỗng = đúng hoàn toàn).
List<String> _mistakes(Map<String, dynamic> expected, RagIntent intent) {
  final today = DateTime.now();
  final start = DateTime(today.year, today.month, today.day);
  final wrong = <String>[];
  void check(String field, Object? want, Object? got) {
    if ('$want' != '$got') wrong.add('$field: muốn $want, được $got');
  }

  check('sport', expected['sport'], intent.sport);
  check('district', expected['district'], intent.district);
  check('unknownArea', expected['unknownArea'], intent.unknownArea);
  check('hour', expected['hour'], intent.hour);
  check('maxPrice', expected['maxPrice'], intent.maxPricePerHour);
  for (final (field, got) in [
    ('cheapest', intent.cheapest),
    ('topRated', intent.topRated),
    ('nearest', intent.nearest),
    ('wantsStats', intent.wantsStats),
    ('goldenHour', intent.goldenHour),
  ]) {
    check(field, expected[field] ?? false, got);
  }
  for (final (field, got) in [('topics', intent.topics), ('amenities', intent.amenities)]) {
    check(field, [...(expected[field] as List? ?? const [])]..sort(), got.toList()..sort());
  }

  DateTime? date;
  if (expected['day'] != null) date = DateTime(start.year, start.month, start.day + (expected['day'] as int));
  if (expected['date'] != null) {
    final p = (expected['date'] as String).split('/').map(int.parse).toList();
    date = DateTime(start.year, p[1], p[0]);
  }
  if (expected['weekday'] != null) {
    date = DateTime(start.year, start.month, start.day + ((expected['weekday'] as int) - start.weekday) % 7);
  }
  check('date', date, intent.dateExplicit ? intent.date : null);
  if (expected['named'] != null) {
    if (!(intent.namedVenue?.name.contains(expected['named'] as String) ?? false)) {
      wrong.add('named: muốn ${expected['named']}, được ${intent.namedVenue?.name}');
    }
  } else if (intent.namedVenue != null) {
    wrong.add('named: không muốn, được ${intent.namedVenue!.name}');
  }
  return wrong;
}

void main() {
  final data = jsonDecode(File('test/data/chatbot_questions.json').readAsStringSync()) as Map<String, dynamic>;

  setUpAll(() async {
    final venues = {
      'documents': [
        _venue(1, 'CLB Pickleball Cầu Giấy Park', 'pickleball', 'Cầu Giấy'),
        _venue(2, 'Sân Cầu Lông Chùa Bộc', 'badminton', 'Đống Đa'),
        _venue(3, 'Sân Bóng Đá Mỹ Đình Arena', 'football', 'Nam Từ Liêm'),
        _venue(4, 'Tennis Thanh Xuân Pro', 'tennis', 'Thanh Xuân'),
      ]
    };
    await http.runWithClient(
        () => RagService.ensureLoaded(force: true),
        () => MockClient((r) async => r.url.path.endsWith('/venues')
            ? http.Response(jsonEncode(venues), 200, headers: {'content-type': 'application/json; charset=utf-8'})
            : http.Response('{}', 200)));
    expect(RagService.venueCount, 4);
  });

  double measure(String set) {
    final questions = (data[set] as List).cast<Map<String, dynamic>>();
    var right = 0;
    for (final item in questions) {
      final wrong = _mistakes(item, RagService.parseIntent(item['q'] as String));
      if (wrong.isEmpty) {
        right++;
      } else {
        // ignore: avoid_print
        print('  [$set] "${item['q']}" -> ${wrong.join('; ')}');
      }
    }
    // ignore: avoid_print
    print('$set: đúng $right/${questions.length} câu (${(100 * right / questions.length).toStringAsFixed(1)}%)');
    return right / questions.length;
  }

  // Ngưỡng chỉ để phát hiện khi sửa luật làm kết quả tụt xuống. Số đo được in ra khi chạy.
  // Trước khi sửa theo bộ này: dev 39/49, giữ riêng 18/25.
  test('nhận môn bóng rổ và không nhầm với bóng đá', () {
    expect(RagService.parseIntent('tìm sân bóng rổ ở Cầu Giấy').sport, 'basketball');
    expect(RagService.parseIntent('Có sân basketball nào không').sport, 'basketball');
    expect(RagService.parseIntent('sân bóng đá ở Cầu Giấy').sport, 'football');
    expect(RagService.sportLabel('basketball'), 'Bóng rổ');
  });

  test('bộ dùng để sửa luật', () => expect(measure('dev'), greaterThanOrEqualTo(0.95)));
  test('bộ giữ riêng để kiểm tra', () => expect(measure('heldout'), greaterThanOrEqualTo(0.75)));
}
