// Gemini: tổng thời gian chờ có giới hạn, và gọi qua cổng trung gian khi bản build không chứa khóa (máy chủ giả).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/services/ai/gemini_service.dart';
import 'package:alobooking/services/ai/rag_service.dart';
import 'package:alobooking/services/session.dart';

RagRetrievalResult _rag() => RagRetrievalResult(
    query: 'giá sân', intent: RagService.parseIntent('giá sân'), chunks: const [], matchedVenues: const [], augmentedPromptText: '', totalVenues: 0);

void main() {
  final key = GeminiService.apiKey, models = GeminiService.models, budget = GeminiService.answerBudget;
  tearDown(() {
    GeminiService.apiKey = key;
    GeminiService.models = models;
    GeminiService.answerBudget = budget;
    GeminiService.proxyUrl = '';
    Session.clear();
  });

  test('model treo thì dừng khi hết tổng thời gian, trả câu cục bộ chứ không thử hết mọi model', () async {
    GeminiService.apiKey = 'khoa-thu';
    GeminiService.models = ['gemini-a', 'gemini-b', 'gemini-c', 'gemini-d'];
    GeminiService.answerBudget = const Duration(milliseconds: 300);
    var calls = 0;
    final watch = Stopwatch()..start();
    final answer = await http.runWithClient(
      () => GeminiService.answer('giá sân', rag: _rag()),
      () => MockClient((r) async {
        calls++;
        await Future<void>.delayed(const Duration(seconds: 2));
        return http.Response('{}', 200);
      }),
    );
    expect(watch.elapsed, lessThan(const Duration(milliseconds: 1500)));
    expect(calls, 1);
    expect(answer, GeminiService.localAnswer(_rag()));
  });

  test('không có khóa: có cổng trung gian và đã đăng nhập thì gọi qua cổng kèm ID token', () async {
    GeminiService.apiKey = '';
    expect(GeminiService.canUseModel, isFalse);
    GeminiService.proxyUrl = 'https://cong.thu';
    expect(GeminiService.canUseModel, isFalse, reason: 'khách chưa đăng nhập không dùng cổng');
    Session.set(idToken: 'token-u', refreshToken: 'r', expiresInSeconds: 3600);
    http.Request? seen;
    final answer = await http.runWithClient(
      () => GeminiService.answer('giá sân', rag: _rag()),
      () => MockClient((r) async {
        seen = r;
        return http.Response(jsonEncode({'candidates': [{'content': {'parts': [{'text': 'Trả lời qua cổng'}]}}]}), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    expect(answer, 'Trả lời qua cổng');
    expect(seen!.url.toString(), startsWith('https://cong.thu/gemini?model='));
    expect(seen!.headers['Authorization'], 'Bearer token-u');
    expect(seen!.headers.keys.map((k) => k.toLowerCase()), isNot(contains('x-goog-api-key')));
  });
}
