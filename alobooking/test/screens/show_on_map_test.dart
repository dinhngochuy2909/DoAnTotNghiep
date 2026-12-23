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

    Future<bool> startRouteOf(WidgetTester tester, {required bool route}) async {
      await _show(
        tester,
        Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              key: const ValueKey('go'),
              onPressed: () => AppNav.showOnMap(ctx, _venue(4), route: route),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await _tapAndOpen(tester, find.byKey(const ValueKey('go')));
      return tester.widget<MapScreen>(find.byType(MapScreen)).startRoute;
    }

    testWidgets('showOnMap: mặc định chỉ phóng tới sân, không vẽ đường', (tester) async {
      expect(await startRouteOf(tester, route: false), isFalse);
    });

    testWidgets('showOnMap với route: bản đồ còn vẽ đường từ vị trí của khách tới sân', (tester) async {
      expect(await startRouteOf(tester, route: true), isTrue);
    });

    testWidgets('màn đặt sân (máy tính): bấm "Chỉ đường" mở bản đồ, nhắm đúng sân đang đặt và vẽ đường tới đó', (tester) async {
      VisualBookingScreen.clock = () => DateTime.now();
      await _show(tester, VisualBookingScreen(venue: _venue(7, name: 'Sân số bảy')));
      expect(find.byKey(const ValueKey('booking-route')), findsOneWidget);
      expect(find.text('Chỉ đường'), findsOneWidget);

      await _tapAndOpen(tester, find.byKey(const ValueKey('booking-route')));

      expect(find.byType(MapScreen), findsOneWidget);
      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.focusVenueId, 7);
      expect(map.startRoute, isTrue);
      expect(map.venues.map((v) => v.id), contains(7));
      // Sân đang đặt hiện ngay trong danh sách bên cạnh bản đồ
      expect(find.byKey(const ValueKey('map-row-7')), findsOneWidget);
    });

    testWidgets('màn đặt sân (điện thoại): nút chỉ đường là biểu tượng và cũng mở đúng sân', (tester) async {
      if (!realFont) return; // cần font thật để bố cục màn hẹp không báo tràn giả
      VisualBookingScreen.clock = () => DateTime.now();
      await _show(tester, VisualBookingScreen(venue: _venue(8)), size: const Size(430, 900));
      expect(find.byTooltip('Chỉ đường đến sân'), findsOneWidget);
      expect(find.text('Chỉ đường'), findsNothing);

      await _tapAndOpen(tester, find.byKey(const ValueKey('booking-route')));
      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.focusVenueId, 8);
      expect(map.startRoute, isTrue);
    });

    testWidgets('nền tảng chưa có bản đồ (Android) thì không hiện nút', (tester) async {
      AppNav.mapSupported = false;
      await _show(tester, VisualBookingScreen(venue: _venue(1)));
      expect(find.byKey(const ValueKey('booking-route')), findsNothing);
    });

    testWidgets('trang chi tiết sân có nút "Chỉ đường" mở đúng sân và vẽ đường', (tester) async {
      await _show(tester, VenueDetailScreen(venue: _venue(5)));
      expect(find.byKey(const ValueKey('detail-route')), findsOneWidget);
      await _tapAndOpen(tester, find.byKey(const ValueKey('detail-route')));
      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.focusVenueId, 5);
      expect(map.startRoute, isTrue);
    });

    testWidgets('trang chi tiết sân không hiện nút khi chưa hỗ trợ bản đồ', (tester) async {
      AppNav.mapSupported = false;
      await _show(tester, VenueDetailScreen(venue: _venue(5)));
      expect(find.byKey(const ValueKey('detail-route')), findsNothing);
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

    testWidgets('mỗi dòng trong danh sách có nút "Chỉ đường"; bấm vào thì chọn sân đó', (tester) async {
      final venues = [for (var i = 1; i <= 3; i++) _venue(i, name: 'Sân $i')];
      await _show(tester, MapScreen(venues: venues));
      for (final v in venues) {
        expect(find.byKey(ValueKey('map-route-${v.id}')), findsOneWidget);
      }
      // Màn rộng: nút có chữ
      expect(find.text('Chỉ đường'), findsNWidgets(3));

      // Dòng được chọn có viền đậm; trước khi bấm chưa dòng nào được chọn
      Color border(int id) {
        final material = tester.widget<Material>(
          find.ancestor(of: find.byKey(ValueKey('map-row-$id')), matching: find.byType(Material)).first,
        );
        return (material.shape as RoundedRectangleBorder).side.color;
      }

      final before = border(2);
      await tester.tap(find.byKey(const ValueKey('map-route-2')));
      await tester.pump();
      expect(border(2), isNot(before));
    });

    testWidgets('nền tảng chưa có bản đồ thì danh sách không có nút "Chỉ đường"', (tester) async {
      AppNav.mapSupported = false;
      await _show(tester, MapScreen(venues: [_venue(1), _venue(2)]));
      expect(find.byKey(const ValueKey('map-route-1')), findsNothing);
      expect(find.text('Chỉ đường'), findsNothing);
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

  group('Chỉ đường tới sân trên trang bản đồ', () {
    final dart = File('lib/widgets/web_map_view_web.dart').readAsStringSync();
    final page = File('web/map.html').readAsStringSync();

    test('thẻ sân có nút "Chỉ đường" cạnh nút "Đặt sân"', () {
      expect(page, contains('class="iw-route-btn" onclick="showRoute('));
      expect(page, contains('class="iw-book-btn" onclick="bookVenue('));
      expect(page, contains('>Chỉ đường</button>'));
    });

    test('đường đi lấy từ máy chủ định tuyến OpenStreetMap, có máy chủ phụ và có đường thẳng dự phòng', () {
      expect(page, contains('https://router.project-osrm.org/route/v1/driving/'));
      expect(page, contains('https://routing.openstreetmap.de/routed-car/route/v1/driving/'));
      expect(page, contains('geometries=geojson'));
      expect(page, contains('drawStraightLine'));
      // quá chậm thì bỏ để thử máy chủ kế tiếp
      expect(page, contains('AbortController'));
      expect(page, contains('ROUTE_TIMEOUT_MS'));
    });

    test('bảng đường đi hiện số km, thời gian ước tính và nút mở Google Maps dẫn đường', () {
      expect(page, contains('id="routeKm"'));
      expect(page, contains('id="routeMin"'));
      expect(page, contains('fmtDistance(route.distance / 1000)'));
      expect(page, contains('https://www.google.com/maps/dir/?api=1&destination='));
      // chỉ là đường dẫn mở ở tab mới, trang vẫn không nạp thư viện Google Maps
      expect(page, contains('rel="noopener"'));
      expect(page, isNot(contains('maps.googleapis.com')));
    });

    test('chữ lấy từ dữ liệu ngoài (tên sân) chỉ được đưa vào bảng bằng textContent', () {
      expect(page, contains("document.getElementById('routeTitle').textContent"));
      expect(page, isNot(contains("getElementById('routeTitle').innerHTML")));
      expect(page, isNot(contains("getElementById('routeNote').innerHTML")));
    });

    test('kết quả của lần chỉ đường cũ bị bỏ khi khách bấm sân khác hoặc tắt chỉ đường', () {
      expect(page, contains('var token = ++routeToken'));
      expect(page, contains('if (token !== routeToken) return;'));
      expect(page, contains('function clearRoute()'));
    });

    test('ứng dụng gửi lệnh ROUTE_TO_VENUE và trang bản đồ xử lý nó', () {
      expect(dart, contains("'ROUTE_TO_VENUE'"));
      expect(dart, contains('void routeToMapVenue(int venueId)'));
      expect(dart, contains('if (widget.initialRoute) routeToMapVenue(id);'));
      expect(page, contains("data.type === 'ROUTE_TO_VENUE'"));
    });
  });

  group('Danh sách từng bước trong bảng đường đi', () {
    final page = File('web/map.html').readAsStringSync();
    String between(String start, String end) {
      final a = page.indexOf(start);
      final b = page.indexOf(end, a + start.length);
      expect(a, greaterThanOrEqualTo(0), reason: 'không thấy $start');
      expect(b, greaterThan(a), reason: 'không thấy $end sau $start');
      return page.substring(a, b);
    }

    test('yêu cầu máy chủ định tuyến trả kèm các bước rẽ', () {
      expect(page, contains('geometries=geojson&steps=true'));
      expect(page, isNot(contains('steps=false')));
      expect(page, contains('buildSteps(route)'));
    });

    test('bảng có nút "Xem các bước đi" và danh sách bước; mỗi loại bước có câu chỉ dẫn tiếng Việt', () {
      expect(page, contains('id="routeStepsBtn"'));
      expect(page, contains('id="routeSteps"'));
      expect(page, contains("'Xem các bước đi ('"));
      expect(page, contains('function stepInstruction(st)'));
      for (final phrase in [
        'Xuất phát',
        'Đã đến nơi',
        'Rẽ trái',
        'Rẽ phải',
        'Quay đầu xe',
        'Vào vòng xuyến',
        'Tại ngã ba',
        'Cuối đường',
        'Nhập làn',
      ]) {
        expect(page, contains(phrase), reason: 'thiếu câu "$phrase"');
      }
      // lối ra vòng xuyến liền sau lối vào chỉ lặp ý, được gộp vào bước trước
      expect(page, contains("type === 'exit roundabout'"));
    });

    test('tên đường lấy từ dữ liệu ngoài chỉ được đưa vào danh sách bước bằng textContent', () {
      final render = between('function stepIconEl(ic)', 'function toggleSteps()');
      expect(render, contains('tx.textContent = s.text;'));
      expect(render, contains('ds.textContent = s.dist;'));
      expect(render, isNot(contains('innerHTML')));
      expect(render, isNot(contains('insertAdjacentHTML')));
      expect(between('function stepInstruction(st)', 'function stepIcon(st)'), isNot(contains('innerHTML')));
    });

    test('đường chim bay không có bước nào để liệt kê; xóa đường thì xóa luôn danh sách bước', () {
      expect(between('function drawStraightLine(', 'function userMarkerOnTop()'), isNot(contains('steps:')));
      expect(between('function clearRoute()', 'var TURN_VI'), contains('renderSteps([])'));
      // đường không kèm bước thì ghi chú gợi ý mở Google Maps
      expect(page, contains("Muốn xem từng bước, mở Google Maps."));
    });

    test('mở hoặc đóng danh sách thì thu phóng lại để bảng không che đường; màn hình thấp thì ẩn danh sách', () {
      expect(between('function toggleSteps()', 'function focusStep(i)'), contains('fitRoute(routePts)'));
      expect(page, contains('function panelClearance()'));
      expect(page, contains('paddingBottomRight: [40, panelClearance()]'));
      expect(page, contains('@media (max-height: 420px)'));
    });
  });
}
