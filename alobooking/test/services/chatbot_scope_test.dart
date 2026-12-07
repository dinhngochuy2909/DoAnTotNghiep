// Trợ lý chỉ trả lời chuyện sân thể thao trên AloBooking: câu lạc đề bị từ chối bằng câu soạn sẵn,
// không tìm sân và không gọi Gemini để trả lời; câu chào hỏi được chào lại.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/services/ai/gemini_service.dart';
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

final _client = MockClient((r) async => r.url.path.endsWith('/venues')
    ? http.Response(
        jsonEncode({
          'documents': [
            _venue(1, 'CLB Pickleball Cầu Giấy Park', 'pickleball', 'Cầu Giấy'),
            _venue(2, 'Sân Cầu Lông Chùa Bộc', 'badminton', 'Đống Đa'),
            _venue(3, 'Sân Bóng Đá Mỹ Đình Arena', 'football', 'Nam Từ Liêm'),
            _venue(4, 'Tennis Thanh Xuân Pro', 'tennis', 'Thanh Xuân'),
          ]
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'})
    : http.Response('{}', 200));

void main() {
  setUpAll(() => http.runWithClient(() => RagService.ensureLoaded(force: true), () => _client));

  test('câu lạc đề bị từ chối, không kèm sân nào', () async {
    const questions = [
      'hôm nay ăn gì',
      '1 + 1 bằng mấy',
      'kể chuyện cười đi',
      'Messi hay Ronaldo giỏi hơn',
      'bóng đá hôm nay ai thắng',
      'luật chơi pickleball',
      'giá vàng hôm nay bao nhiêu',
      'viết code python cho tôi',
      'thủ tướng Việt Nam là ai',
      'sân bay Nội Bài ở đâu',
      'khách sạn gần nhất',
      'quán cà phê ở Cầu Giấy',
      'mua giày ở đâu',
      'mấy giờ rồi',
      'tôi buồn quá',
      'asdfghjkl',
      'gia dinh toi co 4 nguoi',
      'dich sang tieng anh giup minh',
    ];
    for (final q in questions) {
      final rag = await http.runWithClient(() => RagService.retrieve(q), () => _client);
      expect(rag.intent.scope, 'off_topic', reason: q);
      expect(rag.matchedVenues, isEmpty, reason: q);
      expect(GeminiService.localAnswer(rag), GeminiService.offTopicReply, reason: q);
      expect(await GeminiService.answer(q, rag: rag), GeminiService.offTopicReply, reason: q);
    }
  });

  test('câu chào hỏi, cảm ơn được chào lại', () async {
    for (final q in ['xin chào', 'Chào bạn', 'bạn là ai?', 'bạn làm được gì']) {
      final rag = await http.runWithClient(() => RagService.retrieve(q), () => _client);
      expect(rag.intent.scope, 'greeting', reason: q);
      expect(GeminiService.localAnswer(rag), GeminiService.greetingReply, reason: q);
    }
    final thanks = await http.runWithClient(() => RagService.retrieve('cảm ơn nhé'), () => _client);
    expect(GeminiService.localAnswer(thanks), GeminiService.thanksReply);
  });

  test('mọi câu trong bộ đánh giá và các câu ngắn về sân đều được trả lời', () {
    final data = jsonDecode(File('test/data/chatbot_questions.json').readAsStringSync()) as Map<String, dynamic>;
    final evaluated = [
      for (final set in ['dev', 'heldout']) ...(data[set] as List).map((e) => (e as Map<String, dynamic>)['q'] as String),
    ];
    expect(evaluated.length, 74);
    for (final q in evaluated) {
      // bộ đánh giá có cả câu chào ("xin chào"); chỉ cần không câu nào bị từ chối
      expect(RagService.parseIntent(q).scope, isNot('off_topic'), reason: q);
    }
    const questions = [
      'pickleball',
      'cầu lông tối nay',
      'giá bao nhiêu',
      'thời tiết ngày mai thế nào',
      'có khuyến mãi không',
      'mấy giờ mở cửa',
      'thanh toán thế nào',
      'Đà Nẵng có sân không',
      'tìm sân bóng rổ ở Cầu Giấy',
    ];
    for (final q in questions) {
      expect(RagService.parseIntent(q).scope, 'venue', reason: q);
    }
  });

  test('câu nối tiếp dùng lịch sử, câu lạc đề thì không kế thừa môn và quận', () {
    const history = ['Sân cầu lông ở Cầu Giấy'];
    final cheaper = RagService.parseIntent('rẻ hơn thì sao', history: history);
    expect(cheaper.scope, 'venue');
    expect(cheaper.sport, 'badminton');
    expect(RagService.parseIntent('ngày mai thì sao', history: history).scope, 'venue');
    expect(RagService.parseIntent('ngày mai thì sao').scope, 'off_topic');
    final food = RagService.parseIntent('hôm nay ăn gì', history: history);
    expect(food.scope, 'off_topic');
    expect(food.sport, isNull);
  });

  test('Gemini xếp lạc đề được, trừ câu có chữ rõ về sân', () {
    final booking = RagService.parseIntent('tìm sân cầu lông');
    RagService.applyLlmIntent(booking, {'scope': 'off_topic', 'sport': 'badminton'});
    expect(booking.scope, 'venue');

    final health = RagService.parseIntent('cầu lông có tốt cho sức khỏe không');
    expect(health.scope, 'venue');
    RagService.applyLlmIntent(health, {'scope': 'off_topic'});
    expect(health.scope, 'off_topic');

    final tomorrow = RagService.parseIntent('ngày mai thì sao');
    RagService.applyLlmIntent(tomorrow, {'scope': 'venue', 'sport': 'tennis'});
    expect(tomorrow.scope, 'venue');
    expect(tomorrow.sport, 'tennis');
  });
}
