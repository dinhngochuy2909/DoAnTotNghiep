// Cổng chủ sân: thanh bên trên máy tính, tab trên điện thoại, lọc đơn, xóa sân lỗi và bố cục không tràn.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alobooking/screens/owner_screen.dart';
import 'package:alobooking/services/auth_service.dart';
import 'package:alobooking/services/booking_slots.dart';
import 'package:alobooking/services/venue_cache.dart';
import 'package:alobooking/theme/app_theme.dart';

Future<void> _fonts() async {
  final loader = FontLoader('Be Vietnam Pro');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = Uint8List.fromList(File('assets/fonts/BeVietnamPro-$w.ttf').readAsBytesSync());
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Map<String, dynamic> _doc(String path, Map<String, Object> fields) => {
      'name': 'projects/x/databases/(default)/documents/$path',
      'fields': {
        for (final e in fields.entries)
          e.key: e.value is int ? {'integerValue': '${e.value}'} : {'stringValue': '${e.value}'},
      },
    };

final _venues = [
  _doc('venues/1', {
    'id': 1,
    'name': 'Sân Cầu Lông Cầu Giấy Dịch Vọng Hậu Khu Liên Hợp',
    'type': 'badminton',
    'district': 'Cầu Giấy',
    'address': 'Số 1 ngõ 86 phố Duy Tân, phường Dịch Vọng Hậu, Cầu Giấy, Hà Nội',
    'hours': '05:00 – 23:00',
    'price': '80k - 160k/h',
    'approvalStatus': 'approved',
    'ownerId': 'owner_chuan_01',
  }),
  _doc('venues/2', {
    'id': 2,
    'name': 'Pickleball Duy Tân',
    'type': 'pickleball',
    'price': '160k - 280k/h',
    'approvalStatus': 'pending',
    'ownerId': 'owner_chuan_01',
  }),
];

Map<String, dynamic> _booking(String id, String status, String date) => _doc('bookings/$id', {
      'id': id,
      'customer': 'Nguyễn Thị Minh Khai $id',
      'phone': '0912345678',
      'venueName': 'Sân Cầu Lông Cầu Giấy Dịch Vọng Hậu Khu Liên Hợp',
      'field': 'Cầu lông 3',
      'time': '19:00 - 21:00',
      'date': date,
      'amount': '1.320.000đ',
      'status': status,
      'createdAt': '2026-11-20T10:00:00',
    });

final _bookings = [
  _booking('BK-100200300', 'Chờ xác nhận', BookingSlots.formatDate(DateTime.now())),
  _booking('BK-100200301', 'Đã xác nhận', '01/11/2026'),
  _booking('BK-100200302', 'Hoàn thành', '02/11/2026'),
  _booking('BK-100200303', 'Đã hủy', '03/11/2026'),
];

final _payments = [
  _doc('payments/TT-1', {
    'bookingId': 'BK-100200301',
    'customer': 'Nguyễn Thị Minh Khai',
    'amount': '1.320.000đ',
    'method': 'Chuyển khoản VietQR',
    'time': '01/11/2026 18:00',
    'status': 'Thành công',
  }),
];

MockClient _server({bool failDelete = false}) => MockClient((r) async {
      http.Response ok(Object body) => http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
      if (r.method == 'DELETE') return failDelete ? http.Response('{}', 500) : ok({});
      List<Map<String, dynamic>> of(String collection) => switch (collection) {
            'venues' => _venues,
            'bookings' => _bookings,
            'payments' => _payments,
            _ => const [],
          };
      if (r.url.path.endsWith(':runQuery')) {
        final from = jsonDecode(r.body)['structuredQuery']['from'][0]['collectionId'] as String;
        return ok([for (final d in of(from)) {'document': d}]);
      }
      return ok({'documents': of(r.url.path.split('/').last)});
    });

Finder _k(String key) => find.byKey(ValueKey(key));

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _open(WidgetTester tester, Size size, Future<void> Function() body, {int tab = 0, bool failDelete = false}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  VenueCache.clear();
  AuthService.loginAsOwnerDemo();
  addTearDown(() => AuthService.setCurrentUserForTest(null));
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(), home: OwnerScreen(initialVenues: const [], initialTabIndex: tab)));
    await _settle(tester);
    await body();
  }, () => _server(failDelete: failDelete));
}

Future<void> _go(WidgetTester tester, int page) async {
  await tester.ensureVisible(_k('owner-nav-$page'));
  await tester.tap(_k('owner-nav-$page'));
  await _settle(tester);
}

void main() {
  setUpAll(_fonts);

  testWidgets('máy tính: thanh bên theo thứ tự Đơn đặt, Sân của tôi, Doanh thu, Khách quen; bấm để chuyển mục', (tester) async {
    await _open(tester, const Size(1440, 900), () async {
      final tops = [for (final p in [2, 0, 1, 3]) tester.getTopLeft(_k('owner-nav-$p')).dy];
      expect(tops, [...tops]..sort());
      expect(find.text('Cổng chủ sân'), findsOneWidget);
      expect(_k('owner-add-venue'), findsOneWidget, reason: 'mặc định mở mục Sân của tôi');
      expect(find.byType(TabBar), findsNothing);

      await _go(tester, 2);
      expect(find.text('BK-100200300'), findsOneWidget);
      expect(find.text('Chờ xác nhận: 1'), findsOneWidget);
      expect(find.text('Hôm nay: 1 đơn'), findsOneWidget);
    });
  });

  testWidgets('lọc đơn theo trạng thái và tìm theo mã', (tester) async {
    await _open(tester, const Size(1440, 900), () async {
      await tester.tap(_k('owner-booking-filter-Đã xác nhận'));
      await _settle(tester);
      expect(find.text('BK-100200301'), findsOneWidget);
      expect(find.text('BK-100200300'), findsNothing);

      await tester.tap(_k('owner-booking-filter-all'));
      await tester.enterText(_k('owner-booking-search'), '100200303');
      await _settle(tester);
      expect(find.text('BK-100200303'), findsOneWidget);
      expect(find.text('BK-100200301'), findsNothing);

      // chuyển mục rồi quay lại: ô tìm vẫn giữ chữ đã gõ, đúng với danh sách đang lọc
      await _go(tester, 0);
      await _go(tester, 2);
      expect(find.text('100200303'), findsOneWidget);
    }, tab: 2);
  });

  testWidgets('xóa sân không thành công thì báo lỗi, sân vẫn còn', (tester) async {
    await _open(tester, const Size(1440, 900), () async {
      await tester.tap(_k('owner-venue-delete-2'));
      await _settle(tester);
      await tester.tap(_k('owner-venue-confirm-delete'));
      await _settle(tester);
      expect(find.textContaining('Không xóa được sân Pickleball Duy Tân'), findsOneWidget);
      expect(_k('owner-venue-delete-2'), findsOneWidget);
    }, failDelete: true);
  });

  testWidgets('xóa sân thành công thì sân biến khỏi danh sách', (tester) async {
    await _open(tester, const Size(1440, 900), () async {
      await tester.tap(_k('owner-venue-delete-2'));
      await _settle(tester);
      await tester.tap(_k('owner-venue-confirm-delete'));
      await _settle(tester);
      expect(find.textContaining('Đã xóa sân Pickleball Duy Tân'), findsOneWidget);
      expect(_k('owner-venue-delete-2'), findsNothing);
    });
  });

  for (final size in const [Size(360, 800), Size(390, 844), Size(850, 600), Size(1200, 800), Size(1440, 900)]) {
    testWidgets('rộng ${size.width.toInt()}px: cả bốn mục và hộp thoại thêm sân không tràn bố cục', (tester) async {
      await _open(tester, size, () async {
        for (final page in [0, 1, 2, 3]) {
          await _go(tester, page);
          expect(tester.takeException(), isNull, reason: 'mục $page');
          await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: 'cuộn mục $page');
        }
        await _go(tester, 0);
        await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
        await _settle(tester);
        await tester.tap(_k('owner-add-venue'));
        await _settle(tester);
        expect(_k('owner-venue-save'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'hộp thoại thêm sân');
      });
    });
  }
}
