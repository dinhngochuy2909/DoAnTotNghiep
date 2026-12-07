// Cấu hình trợ lý AI do quản trị viên đặt: đọc/ghi Firestore, áp vào lời gọi Gemini, danh sách model.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/services/ai/chatbot_config.dart';
import 'package:alobooking/services/ai/gemini_service.dart';
import 'package:alobooking/services/ai/rag_service.dart';
import 'package:alobooking/services/session.dart';

RagRetrievalResult _venueQuestion() => RagRetrievalResult(
    query: 'sân cầu lông', intent: RagIntent(DateTime(2026, 12, 7)), chunks: const [], matchedVenues: const [], augmentedPromptText: '', totalVenues: 0);

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

http.Response _reply(String text) => _json({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': text}
            ]
          }
        }
      ]
    });

Map<String, dynamic> _model(String id, [List<String> methods = const ['generateContent']]) =>
    {'name': 'models/$id', 'supportedGenerationMethods': methods};

void main() {
  final key = GeminiService.apiKey, models = GeminiService.models;
  setUp(() {
    GeminiService.apiKey = 'khoa-thu';
    GeminiService.models = ['gemini-a', 'gemini-b'];
  });
  tearDown(() {
    GeminiService.apiKey = key;
    GeminiService.models = models;
    GeminiService.proxyUrl = '';
    GeminiService.config = const ChatbotConfig();
    Session.clear();
  });

  test('đọc từ Firestore: thiếu thì mặc định, sai thì bỏ, ngoài khoảng thì kéo về giới hạn', () {
    expect(ChatbotConfig.fromFirestoreFields({}).sameAs(const ChatbotConfig()), isTrue);
    final c = ChatbotConfig.fromFirestoreFields({
      'model': {'stringValue': '../models/khac'},
      'temperature': {'integerValue': '7'},
      'maxOutputTokens': {'integerValue': '10'},
      'extraInstructions': {'stringValue': 'a' * 5000},
      'useModel': {'booleanValue': false},
    });
    expect(c.model, '');
    expect(c.temperature, 1.0);
    expect(c.maxOutputTokens, ChatbotConfig.minTokens);
    expect(c.extraInstructions.length, ChatbotConfig.maxExtraLength);
    expect(c.useModel, isFalse);
    const saved = ChatbotConfig(model: 'gemini-flash-latest', temperature: 0.7, maxOutputTokens: 4000, extraInstructions: 'xưng mình', useModel: false);
    final back = ChatbotConfig.fromFirestoreFields(jsonDecode(jsonEncode(saved.toFirestoreFields())) as Map<String, dynamic>);
    expect(back.sameAs(saved), isTrue);
  });

  test('tải và lưu ở settings/chatbot; chưa lưu lần nào thì mặc định, lỗi thì null', () async {
    final requests = <http.Request>[];
    var status = 404;
    final client = MockClient((r) async {
      requests.add(r);
      return _json({'fields': const ChatbotConfig(model: 'gemini-x').toFirestoreFields()}, status);
    });
    await http.runWithClient(() async {
      expect((await ChatbotConfig.load())!.model, '');
      status = 200;
      expect((await ChatbotConfig.load())!.model, 'gemini-x');
      expect(await ChatbotConfig.save(const ChatbotConfig(model: 'gemini-y')), isTrue);
      status = 403;
      expect(await ChatbotConfig.load(), isNull);
      expect(await ChatbotConfig.save(const ChatbotConfig()), isFalse);
    }, () => client);
    expect(requests.every((r) => r.url.path.endsWith('/documents/settings/chatbot')), isTrue);
    expect(requests[2].method, 'PATCH');
    expect(jsonDecode(requests[2].body)['fields']['model']['stringValue'], 'gemini-y');
  });

  test('câu trả lời dùng model đã chọn trước, đúng độ tự do, độ dài và hướng dẫn thêm', () async {
    GeminiService.config = const ChatbotConfig(model: 'gemini-chon', temperature: 0.8, maxOutputTokens: 900, extraInstructions: 'Gọi khách là bạn.');
    expect(GeminiService.answerModels, ['gemini-chon', 'gemini-a', 'gemini-b']);
    final requests = <http.Request>[];
    final client = MockClient((r) async {
      requests.add(r);
      return r.url.path.contains('gemini-chon') ? _json({}, 503) : _reply('Có sân nhé.');
    });
    final text = await http.runWithClient(() => GeminiService.answer('sân cầu lông', rag: _venueQuestion()), () => client);
    expect(text, 'Có sân nhé.', reason: 'model chọn quá tải thì chuyển sang bản dự phòng');
    expect(requests.map((r) => r.url.pathSegments.last), ['gemini-chon:generateContent', 'gemini-a:generateContent']);
    final body = jsonDecode(requests.first.body) as Map<String, dynamic>;
    expect(body['generationConfig'], {'temperature': 0.8, 'maxOutputTokens': 900});
    final system = body['systemInstruction']['parts'][0]['text'] as String;
    expect(system, contains('Chỉ hỗ trợ chuyện sân thể thao'));
    expect(system, endsWith('Gọi khách là bạn.'));
  });

  test('chọn model trùng bản mặc định thì không gọi hai lần', () {
    GeminiService.config = const ChatbotConfig(model: 'gemini-b');
    expect(GeminiService.answerModels, ['gemini-b', 'gemini-a']);
  });

  test('tắt Gemini thì chatbot không gọi mạng, trả lời bằng dữ liệu truy xuất', () async {
    GeminiService.config = const ChatbotConfig(useModel: false);
    expect(GeminiService.canUseModel, isFalse);
    expect(GeminiService.reachable, isTrue, reason: 'quản trị viên vẫn thử được model');
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return _reply('x');
    });
    final rag = _venueQuestion();
    await http.runWithClient(() async {
      expect(await GeminiService.answer('sân cầu lông', rag: rag), GeminiService.localAnswer(rag));
      expect(await GeminiService.understand('sân cầu lông'), isNull);
    }, () => client);
    expect(calls, 0);
  });

  test('danh sách model: chỉ model trò chuyện, bí danh latest trước, rồi bản mới trước', () async {
    final body = {
      'models': [
        _model('gemini-2.5-flash'),
        _model('gemini-3.8-flash'),
        _model('gemini-4-neon'),
        _model('gemini-flash-latest'),
        _model('gemini-3.8-flash-tts'),
        _model('gemini-3-pro-image'),
        _model('gemini-robotics-er-2-preview'),
        _model('gemma-4-31b-it'),
        _model('gemini-embedding-001', ['embedContent']),
        _model('gemini-3.5-flash-lite'),
      ]
    };
    late http.Request sent;
    final client = MockClient((r) async {
      sent = r;
      return _json(body);
    });
    final list = await http.runWithClient(GeminiService.listModels, () => client);
    expect(list!.map((m) => m.id), ['gemini-flash-latest', 'gemini-4-neon', 'gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-2.5-flash']);
    expect(sent.headers['x-goog-api-key'], 'khoa-thu');

    // bản web công khai: không có khóa, hỏi máy chủ trung gian bằng phiên đăng nhập
    GeminiService.apiKey = '';
    GeminiService.proxyUrl = 'https://cong.thu';
    expect(await http.runWithClient(GeminiService.listModels, () => client), isNull, reason: 'chưa đăng nhập');
    Session.set(idToken: 'the', refreshToken: 'lam-moi', expiresInSeconds: 3600);
    await http.runWithClient(GeminiService.listModels, () => client);
    expect(sent.method, 'GET');
    expect(sent.url.toString(), 'https://cong.thu/gemini');
    expect(sent.headers['Authorization'], 'Bearer the');
    expect(sent.headers.containsKey('x-goog-api-key'), isFalse);
  });

  test('thử model: báo chạy được kèm câu trả lời, hoặc nói rõ lỗi', () async {
    var status = 200;
    final client = MockClient((r) async => status == 200 ? _reply('Mình giúp tìm sân.') : _json({}, status));
    await http.runWithClient(() async {
      final ok = await GeminiService.testModel('gemini-a', const ChatbotConfig());
      expect(ok.ok, isTrue);
      expect(ok.message, contains('Mình giúp tìm sân.'));
      for (final (code, word) in [(429, 'thanh toán'), (503, 'quá tải'), (404, 'không dùng được'), (500, '500')]) {
        status = code;
        final r = await GeminiService.testModel('gemini-a', const ChatbotConfig());
        expect(r.ok, isFalse);
        expect(r.message, contains(word));
      }
    }, () => client);
  });
}
