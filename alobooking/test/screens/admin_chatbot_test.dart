// Mục "Trợ lý AI" của trang quản trị: xem cấu hình đang lưu, chọn model, thử rồi lưu.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/data/venues_data.dart';
import 'package:alobooking/screens/admin_screen.dart';
import 'package:alobooking/services/ai/chatbot_config.dart';
import 'package:alobooking/services/ai/gemini_service.dart';

Future<void> _loadRealFont() async {
  final f = File('C:/Windows/Fonts/segoeui.ttf');
  if (!f.existsSync()) return;
  final loader = FontLoader('Be Vietnam Pro')..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await loader.load();
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

/// Firestore giả cho `settings/chatbot` và Gemini giả.
class _FakeServer {
  Map<String, dynamic>? saved;
  int configStatus = 200, saveStatus = 200, testStatus = 200;
  final List<http.Request> writes = [];

  Future<http.Response> handle(http.Request r) async {
    if (r.url.path.endsWith('/settings/chatbot')) {
      if (r.method == 'PATCH') {
        writes.add(r);
        if (saveStatus == 200) saved = (jsonDecode(r.body)['fields'] as Map).cast<String, dynamic>();
        return _json({}, saveStatus);
      }
      if (configStatus != 200) return _json({}, configStatus);
      return saved == null ? _json({}, 404) : _json({'fields': saved});
    }
    if (r.url.path.endsWith('/v1beta/models')) {
      return _json({
        'models': [
          for (final id in ['gemini-3.5-flash-lite', 'gemini-3.8-flash', 'gemini-flash-latest'])
            {'name': 'models/$id', 'supportedGenerationMethods': ['generateContent']},
        ]
      });
    }
    if (r.url.path.endsWith(':generateContent')) {
      if (testStatus != 200) return _json({}, testStatus);
      return _json({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'Mình giúp khách tìm sân.'}
              ]
            }
          }
        ]
      });
    }
    return _json({}, 404);
  }
}

Finder _k(String key) => find.byKey(ValueKey(key));

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _openTab(WidgetTester tester, {Size size = const Size(1440, 1200)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: AdminScreen(initialVenues: sampleVenues, initialTabIndex: 6)));
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_k(key));
  await tester.pump();
  await tester.tap(_k(key));
  await _settle(tester);
}

Future<void> _choose(WidgetTester tester, String label) async {
  await _tap(tester, 'chatbot-model');
  await tester.tap(find.text(label).last);
  await _settle(tester);
}

void main() {
  final key = GeminiService.apiKey;
  setUpAll(_loadRealFont);
  setUp(() => GeminiService.apiKey = 'khoa-thu');
  tearDown(() {
    GeminiService.apiKey = key;
    GeminiService.config = const ChatbotConfig();
  });

  testWidgets('chọn model, thử thành công rồi lưu: ghi đúng settings/chatbot', (tester) async {
    final server = _FakeServer();
    await http.runWithClient(() async {
      await _openTab(tester);
      expect(find.text('Mô hình trả lời'), findsOneWidget);
      expect(find.textContaining('Có 3 model trò chuyện'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(_k('chatbot-save')).onPressed, isNull, reason: 'chưa đổi gì');

      await _choose(tester, 'gemini-3.8-flash');
      await _tap(tester, 'chatbot-test');
      expect(find.textContaining('Mình giúp khách tìm sân.'), findsOneWidget);
      await tester.ensureVisible(_k('chatbot-extra'));
      await tester.enterText(_k('chatbot-extra'), 'Gọi khách là bạn.');
      await _settle(tester);
      await _tap(tester, 'chatbot-save');

      expect(server.writes, hasLength(1));
      expect(server.saved!['model']['stringValue'], 'gemini-3.8-flash');
      expect(server.saved!['extraInstructions']['stringValue'], 'Gọi khách là bạn.');
      expect(GeminiService.config.model, 'gemini-3.8-flash');
      expect(find.textContaining('Đã lưu cấu hình'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(server.handle));
  });

  testWidgets('model thử lỗi thì hỏi lại trước khi lưu', (tester) async {
    final server = _FakeServer()..testStatus = 429;
    await http.runWithClient(() async {
      await _openTab(tester);
      await _choose(tester, 'gemini-3.8-flash');
      await _tap(tester, 'chatbot-test');
      expect(find.textContaining('Lỗi 429'), findsOneWidget);
      await _tap(tester, 'chatbot-save');
      expect(find.text('Model chưa thử thành công'), findsOneWidget);
      await tester.tap(find.text('Quay lại'));
      await _settle(tester);
      expect(server.writes, isEmpty);
      await _tap(tester, 'chatbot-save');
      await tester.tap(_k('chatbot-save-anyway'));
      await _settle(tester);
      expect(server.writes, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(server.handle));
  });

  testWidgets('mở lại thấy cấu hình đã lưu; tắt Gemini và lưu lỗi thì báo', (tester) async {
    final server = _FakeServer()
      ..saved = const ChatbotConfig(model: 'gemini-flash-latest', temperature: 0.6).toFirestoreFields()
      ..saveStatus = 403;
    await http.runWithClient(() async {
      await _openTab(tester, size: const Size(390, 844));
      expect(find.textContaining('gemini-flash-latest  ·  luôn là bản mới nhất'), findsOneWidget);
      expect(find.text('Độ tự do khi viết: 0.6'), findsOneWidget);
      await _tap(tester, 'chatbot-use-model');
      await _tap(tester, 'chatbot-save');
      expect(find.textContaining('Không lưu được'), findsOneWidget);
      expect(GeminiService.config.useModel, isTrue);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(server.handle));
  });

  testWidgets('đọc cấu hình lỗi thì không cho sửa đè, có nút thử lại', (tester) async {
    final server = _FakeServer()..configStatus = 500;
    await http.runWithClient(() async {
      await _openTab(tester);
      expect(find.textContaining('Không đọc được cấu hình'), findsOneWidget);
      expect(_k('chatbot-save'), findsNothing);
      server.configStatus = 200;
      await _tap(tester, 'chatbot-retry');
      expect(find.text('Mô hình trả lời'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(server.handle));
  });
}
