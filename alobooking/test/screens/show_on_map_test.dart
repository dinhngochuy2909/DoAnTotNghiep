import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alobooking/models/venue.dart';
import 'package:alobooking/screens/map_screen.dart';
import 'package:alobooking/screens/venue_detail_screen.dart';
import 'package:alobooking/screens/visual_booking_screen.dart';
import 'package:alobooking/widgets/app_top_nav.dart';

Venue _venue(int id, {String name = 'Cụm sân thử nghiệm', String type = 'pickleball'}) => Venue(
      id: id,
      name: name,
      type: type,
      district: 'Cầu Giấy',
      distance: '1.0km',
      address: '$id Phố Thử, Cầu Giấy, Hà Nội',
      hours: '06:00 – 23:00',
      tags: const ['Mái che'],
      rating: 4.5,
      price: '100k - 200k/h',
      lat: 21.03,
      lng: 105.8,
      image: '',
      logo: '',
    );

/// Test mặc định dùng font Ahem nên báo tràn giả ở màn hình hẹp; nạp Segoe UI nếu máy có.
Future<bool> _loadRealFont() async {
  final f = File('C:/Windows/Fonts/segoeui.ttf');
  if (!f.existsSync()) return false;
  final loader = FontLoader('TestSans')..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await loader.load();
  return true;
}

Future<void> _show(WidgetTester tester, Widget home, {Size size = const Size(1000, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'TestSans'), home: home));
  // Không dùng pumpAndSettle: các màn hình này có gọi mạng (trong test luôn lỗi)
  await tester.pump(const Duration(milliseconds: 500));
}

/// Bấm xong, đợi màn hình mới trượt vào: cần hai khung hình (một để đẩy màn, một để vẽ nó).
Future<void> _tapAndOpen(WidgetTester tester, Finder button) async {
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  var realFont = false;
  setUpAll(() async => realFont = await _loadRealFont());
  setUp(() {
    AppNav.mapSupported = true;
    AppNav.venues = const [];
  });
  tearDown(() {
    AppNav.mapSupported = kIsWeb;
    AppNav.venues = const [];
    VisualBookingScreen.clock = DateTime.now;
  });

  group('Mở bản đồ tới đúng sân', () {
    Future<List<int>> openFrom(WidgetTester tester, Venue v) async {
      await _show(
        tester,
        Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(key: const ValueKey('go'), onPressed: () => AppNav.showOnMap(ctx, v), child: const Text('go')),
          ),
        ),
      );
      await _tapAndOpen(tester, find.byKey(const ValueKey('go')));
      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.focusVenueId, v.id);
      return map.venues.map((x) => x.id).toList();
    }

    testWidgets('showOnMap: danh sách chung chưa tải thì bản đồ vẫn có đúng sân đang xem', (tester) async {
      expect(await openFrom(tester, _venue(3)), [3]);
    });

    testWidgets('showOnMap: sân thuộc danh sách chung thì giữ nguyên danh sách, không thêm trùng', (tester) async {
      AppNav.venues = [_venue(1), _venue(2), _venue(3)];
      expect(await openFrom(tester, _venue(2)), [1, 2, 3]);
    });

    testWidgets('showOnMap: sân chưa có trong danh sách chung thì được thêm vào cuối', (tester) async {
      AppNav.venues = [_venue(1), _venue(2)];
      expect(await openFrom(tester, _venue(9)), [1, 2, 9]);
    });

    testWidgets('màn đặt sân (máy tính): bấm "Xem bản đồ" mở bản đồ và nhắm đúng sân đang đặt', (tester) async {
      VisualBookingScreen.clock = () => DateTime.now();
      await _show(tester, VisualBookingScreen(venue: _venue(7, name: 'Sân số bảy')));
      expect(find.byKey(const ValueKey('booking-map')), findsOneWidget);
      expect(find.text('Xem bản đồ'), findsOneWidget);

      await _tapAndOpen(tester, find.byKey(const ValueKey('booking-map')));

      expect(find.byType(MapScreen), findsOneWidget);
      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.focusVenueId, 7);
      expect(map.venues.map((v) => v.id), contains(7));
      // Sân đang đặt hiện ngay trong danh sách bên cạnh bản đồ
      expect(find.byKey(const ValueKey('map-row-7')), findsOneWidget);
    });

    testWidgets('màn đặt sân (điện thoại): nút bản đồ là biểu tượng và cũng mở đúng sân', (tester) async {
      if (!realFont) return; // cần font thật để bố cục màn hẹp không báo tràn giả
      VisualBookingScreen.clock = () => DateTime.now();
      await _show(tester, VisualBookingScreen(venue: _venue(8)), size: const Size(430, 900));
      expect(find.byTooltip('Xem sân trên bản đồ'), findsOneWidget);
      expect(find.text('Xem bản đồ'), findsNothing);

      await _tapAndOpen(tester, find.byKey(const ValueKey('booking-map')));
      expect(tester.widget<MapScreen>(find.byType(MapScreen)).focusVenueId, 8);
    });

    testWidgets('nền tảng chưa có bản đồ (Android) thì không hiện nút', (tester) async {
      AppNav.mapSupported = false;
      await _show(tester, VisualBookingScreen(venue: _venue(1)));
      expect(find.byKey(const ValueKey('booking-map')), findsNothing);
    });

    testWidgets('trang chi tiết sân có nút "Xem trên bản đồ" mở đúng sân', (tester) async {
      await _show(tester, VenueDetailScreen(venue: _venue(5)));
      expect(find.byKey(const ValueKey('detail-map')), findsOneWidget);
      await _tapAndOpen(tester, find.byKey(const ValueKey('detail-map')));
      expect(tester.widget<MapScreen>(find.byType(MapScreen)).focusVenueId, 5);
    });

    testWidgets('trang chi tiết sân không hiện nút khi chưa hỗ trợ bản đồ', (tester) async {
      AppNav.mapSupported = false;
      await _show(tester, VenueDetailScreen(venue: _venue(5)));
      expect(find.byKey(const ValueKey('detail-map')), findsNothing);
    });
  });

  group('Màn bản đồ với sân cần xem', () {
    double top(WidgetTester tester, int id) => tester.getTopLeft(find.byKey(ValueKey('map-row-$id'))).dy;

    testWidgets('sân cần xem đứng đầu danh sách; không có thì giữ nguyên thứ tự', (tester) async {
      final venues = [for (var i = 1; i <= 4; i++) _venue(i, name: 'Sân $i')];

      await _show(tester, MapScreen(venues: venues, focusVenueId: 3));
      expect(top(tester, 3), lessThan(top(tester, 1)));
      expect(top(tester, 1), lessThan(top(tester, 2)));

      await _show(tester, MapScreen(venues: venues));
      expect(top(tester, 1), lessThan(top(tester, 2)));
      expect(top(tester, 2), lessThan(top(tester, 3)));
    });

    testWidgets('mã sân không có trong danh sách thì bỏ qua, bản đồ vẫn mở bình thường', (tester) async {
      final venues = [for (var i = 1; i <= 3; i++) _venue(i)];
      await _show(tester, MapScreen(venues: venues, focusVenueId: 99));
      expect(find.byKey(const ValueKey('map-row-1')), findsOneWidget);
      expect(top(tester, 1), lessThan(top(tester, 2)));
    });

    testWidgets('chọn cách sắp xếp khác thì không ghim sân cần xem lên đầu nữa', (tester) async {
      final venues = [
        _venue(1).copyWith(rating: 5.0),
        _venue(2).copyWith(rating: 4.0),
        _venue(3).copyWith(rating: 3.0),
      ];
      await _show(tester, MapScreen(venues: venues, focusVenueId: 3));
      expect(top(tester, 3), lessThan(top(tester, 1)));

      await tester.tap(find.byKey(const ValueKey('map-sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đánh giá cao').last);
      await tester.pumpAndSettle();
      expect(top(tester, 1), lessThan(top(tester, 2)));
      expect(top(tester, 2), lessThan(top(tester, 3)));
    });
  });

  group('Gửi lệnh phóng tới sân sang trang bản đồ', () {
    final dart = File('lib/widgets/web_map_view_web.dart').readAsStringSync();
    final page = File('web/map.html').readAsStringSync();

    test('ứng dụng hẹn lệnh phóng sau lần gửi danh sách cuối, vì trang bản đồ vẽ lại ghim mỗi lần nhận danh sách', () {
      expect(dart, contains('initialFocusVenueId'));
      expect(dart, contains('_scheduleFocus'));
      expect(dart, contains('_focusTimer?.cancel()'));
      expect(dart, contains("'FOCUS_VENUE'"));
    });

    test('nhiều bản đồ xếp chồng: chỉ bản mới nhất nhận thông điệp và lệnh gửi vào khung đang hiện', () {
      // Đã quan sát trên Chrome: bản đồ → Đặt sân → Xem bản đồ để lại iframe cũ (bị ẩn) trong trang cùng mã với iframe mới
      expect(dart, contains('_liveMaps'));
      expect(dart, contains('if (!_isNewest) return;'));
      expect(dart, contains('_activeFrame()'));
      expect(dart, contains("querySelectorAll('#venue-map-frame')"));
      expect(dart, isNot(contains("getElementById('venue-map-frame')")));
    });

    test('trang bản đồ có xử lý FOCUS_VENUE: phóng tới ghim và mở thẻ sân', () {
      expect(page, contains("data.type === 'FOCUS_VENUE'"));
      expect(page, contains('zoomToShowLayer'));
      expect(page, contains('openPopup'));
    });
  });
}
