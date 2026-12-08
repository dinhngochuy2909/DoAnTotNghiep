import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/screens/home_screen.dart';
import 'package:alobooking/services/auth_service.dart';

String _today() {
  final n = DateTime.now();
  return '${n.day.toString().padLeft(2, '0')}/${n.month.toString().padLeft(2, '0')}/${n.year}';
}

Map<String, dynamic> _booking(String id, String amount, String status) => {
      'name': 'x/bookings/$id',
      'fields': {
        for (final e in {'date': _today(), 'amount': amount, 'status': status, 'customer': 'Khách $id', 'phone': id}.entries)
          e.key: {'stringValue': e.value},
      },
    };

void main() {
  setUp(AuthService.loginAsAdminDemo);
  tearDown(AuthService.logout);

  testWidgets('Thanh quản trị tính doanh thu và số đơn hôm nay từ đơn thật, không gõ cứng', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fake = MockClient((request) async {
      final docs = request.url.path.endsWith('/bookings')
          ? [_booking('BK-1', '120.000đ', 'Đã xác nhận'), _booking('BK-2', '80.000đ', 'Hoàn thành'), _booking('BK-3', '90.000đ', 'Đã hủy')]
          : <Map<String, dynamic>>[];
      return http.Response(jsonEncode({'documents': docs}), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      tester.takeException(); // phông thử rộng hơn phông thật nên có thể báo tràn giả

      expect(find.text('200k'), findsOneWidget, reason: 'tổng tiền hai đơn không hủy của hôm nay');
      expect(find.text('2'), findsWidgets);
      expect(find.text('4.25Tr'), findsNothing);
      expect(find.text('28'), findsNothing);
    }, () => fake);
  });
}
