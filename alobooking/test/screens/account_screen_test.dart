import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/models/user.dart';
import 'package:alobooking/screens/account_screen.dart';
import 'package:alobooking/services/auth_service.dart';

// Màn "Tài khoản": máy tính có thanh điều hướng trên và hai cột; điện thoại là một cột cuộn có thanh dưới.
// Trong khung 430px, thẻ phải trải hết chiều rộng, không bị bóp đến mức chữ xếp mỗi dòng một ký tự.

Future<void> _loadFont() async {
  final f = File('C:/Windows/Fonts/segoeui.ttf');
  if (!f.existsSync()) return;
  final loader = FontLoader('TestSans')..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await loader.load();
}

/// Mở màn hình và trả về các lỗi framework (tràn bố cục...) phát sinh khi dựng. Luôn khôi phục
/// FlutterError.onError trước khi trả về, để lỗi ở các bước sau của test được báo bình thường.
Future<List<String>> _open(WidgetTester tester, Size size) async {
  final errors = <String>[];
  final old = FlutterError.onError;
  FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
  try {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'TestSans'),
      home: const AccountScreen(venues: []),
    ));
    await tester.pump(const Duration(milliseconds: 300));
  } finally {
    FlutterError.onError = old;
  }
  return errors;
}

void main() {
  setUpAll(_loadFont);
  setUp(() => AuthService.setCurrentUserForTest(null));

  for (final size in const [Size(360, 800), Size(390, 844), Size(430, 932)]) {
    testWidgets('Điện thoại ${size.width.toInt()}px: thẻ tài khoản đọc được, không tràn bố cục', (tester) async {
      final errors = await _open(tester, size);

      final msg = find.textContaining('Bạn chưa đăng nhập');
      await tester.ensureVisible(msg);
      // Câu dài phải trải trên chiều rộng thẻ, không bị bẻ từng ký tự
      expect(tester.getSize(msg).width, greaterThan(200));
      expect(tester.getSize(msg).height, lessThan(80));
      expect(errors, isEmpty);
    });
  }

  testWidgets('Máy tính 1440px: thẻ nằm giữa dưới thanh điều hướng, không lỗi', (tester) async {
    final errors = await _open(tester, const Size(1440, 900));
    final msg = find.textContaining('Bạn chưa đăng nhập');
    expect(tester.getTopLeft(msg).dx, greaterThan(320), reason: 'nội dung không kéo hết chiều rộng màn hình');
    expect(find.byKey(const ValueKey('nav-home')), findsOneWidget);
    expect(errors, isEmpty);
  });

  for (final size in const [Size(360, 800), Size(1440, 900)]) {
    testWidgets('Đã đăng nhập ${size.width.toInt()}px: hiện lịch sắp tới, thông báo và thông tin', (tester) async {
      AuthService.setCurrentUserForTest(
          AppUser(uid: 'u1', fullName: 'Khách Thử', email: 'k@example.com', phone: '0900000000'));
      final next = DateTime.now().add(const Duration(days: 2));
      final date = '${next.day.toString().padLeft(2, '0')}/${next.month.toString().padLeft(2, '0')}/${next.year}';
      Map<String, dynamic> doc(String path, Map<String, String> fields) => {
            'document': {
              'name': 'x/$path',
              'fields': {for (final e in fields.entries) e.key: {'stringValue': e.value}},
            }
          };
      final fake = MockClient((request) async {
        final body = request.body.contains('"notifications"')
            ? [doc('notifications/n1', {'userId': 'u1', 'title': 'Đơn đã xác nhận', 'message': 'Hẹn gặp ở sân'})]
            : [
                doc('bookings/BK-1', {
                  'venueName': 'Sân thử',
                  'field': 'Sân 2',
                  'date': date,
                  'time': '18:00 - 19:00',
                  'status': 'Đã xác nhận',
                  'userId': 'u1',
                })
              ];
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });

      late List<String> errors;
      await http.runWithClient(() async {
        errors = await _open(tester, size);
        await tester.pumpAndSettle();
      }, () => fake);

      expect(find.text('Sân thử'), findsOneWidget);
      expect(find.text('Đơn đã xác nhận'), findsOneWidget);
      expect(find.text('k@example.com'), findsOneWidget);
      expect(find.text('Cá nhân hóa trải nghiệm'), findsOneWidget);
      expect(errors, isEmpty);
    });
  }
}
