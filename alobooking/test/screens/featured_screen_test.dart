// Màn Nổi bật: sân nào được xếp hạng, xếp theo thứ tự nào, và bố cục không tràn.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alobooking/models/venue.dart';
import 'package:alobooking/screens/featured_screen.dart';
import 'package:alobooking/services/firestore_service.dart';

Venue _v(int id, {String type = 'badminton', double rating = 4.5, String price = '80k - 100k/h', String status = 'approved', String source = ''}) => Venue(
    id: id, name: 'Sân $id', type: type, district: 'Cầu Giấy', distance: '1km', address: 'Hà Nội', hours: '05:00 – 23:00', tags: const [],
    rating: rating, price: price, lat: 21, lng: 105, image: '', logo: '', approvalStatus: status, source: source);

Future<bool> _loadRealFont() async {
  final f = File('C:/Windows/Fonts/segoeui.ttf');
  if (!f.existsSync()) return false;
  final loader = FontLoader('TestSans')..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await loader.load();
  return true;
}

Finder _k(String key) => find.byKey(ValueKey(key));

Future<void> _pump(WidgetTester tester, List<Venue> venues, {double width = 1280, List<ReviewItem> reviews = const []}) async {
  tester.view.physicalSize = Size(width, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'TestSans'), home: FeaturedScreen(venues: venues, loadReviews: () async => reviews)));
  await tester.pump(const Duration(seconds: 1));
}

bool _inside(String key, String text) => find.descendant(of: _k(key), matching: find.text(text)).evaluate().isNotEmpty;

void main() {
  var realFont = false;
  setUpAll(() async => realFont = await _loadRealFont());

  group('Xếp hạng', () {
    test('chỉ xếp sân đặt được thật: bỏ sân chờ duyệt, minh họa, dữ liệu mở, chưa có giá', () {
      final list = FeaturedScreen.rank([
        _v(1),
        _v(2, status: 'pending'),
        _v(3, source: 'demo'),
        _v(4, source: 'osm'),
        _v(5, price: 'Liên hệ'),
        _v(6, rating: 0),
      ], FeaturedSort.rating);
      expect(list.map((v) => v.id), [1]);
    });

    test('đánh giá cao: điểm trước, cùng điểm thì sân nhiều lượt đánh giá hơn đứng trên', () {
      final list = FeaturedScreen.rank([_v(1, rating: 4.5), _v(2, rating: 4.9), _v(3, rating: 4.5)], FeaturedSort.rating, reviewCounts: {3: 2});
      expect(list.map((v) => v.id), [2, 3, 1]);
    });

    test('giá mềm: giá thấp nhất trước (kể cả sân chưa có điểm); lọc theo môn; tối đa mười sân', () {
      final list = FeaturedScreen.rank(
          [_v(1, price: '90k - 100k/h'), _v(2, price: '70k - 200k/h', rating: 0), _v(3, price: '60k - 90k/h', type: 'tennis')],
          FeaturedSort.price,
          sport: 'badminton');
      expect(list.map((v) => v.id), [2, 1]);
      expect(FeaturedScreen.rank([for (var i = 1; i <= 15; i++) _v(i)], FeaturedSort.rating), hasLength(FeaturedScreen.maxRanked));
    });
  });

  testWidgets('bục ba sân đầu, danh sách từ hạng 4 có số thứ hạng, đổi cách xếp thì đổi thứ tự', (tester) async {
    final venues = [
      for (var i = 1; i <= 5; i++) _v(i, rating: 5.0 - i * 0.1, price: '${100 - i * 5}k - 200k/h'),
    ];
    await _pump(tester, venues, reviews: [
      ReviewItem(id: 'a', venueId: 1, userId: 'u', userName: 'A', stars: 5, comment: ''),
    ]);
    expect(_inside('featured-podium-1', 'Sân 1'), isTrue);
    expect(_inside('featured-podium-2', 'Sân 2'), isTrue);
    expect(_inside('featured-podium-3', 'Sân 3'), isTrue);
    expect(_inside('featured-row-4', 'Sân 4'), isTrue);
    expect(_inside('featured-row-5', '#5'), isTrue, reason: 'phải thấy số thứ hạng');
    expect(find.textContaining('1 đánh giá'), findsOneWidget);

    await tester.tap(_k('featured-sort-price'));
    await tester.pump(const Duration(seconds: 1));
    expect(_inside('featured-podium-1', 'Sân 5'), isTrue);
    expect(_inside('featured-podium-1', 'từ 75k'), isTrue);
  });

  testWidgets('lọc theo môn không có sân thì nói rõ', (tester) async {
    await _pump(tester, [_v(1)]);
    await tester.tap(_k('featured-sport-tennis'));
    await tester.pump(const Duration(seconds: 1));
    expect(_k('featured-empty'), findsOneWidget);
    expect(_k('featured-podium-1'), findsNothing);
  });

  testWidgets('máy tính: thanh điều hướng chung, hạng 1 đứng giữa và cao hơn hai hạng kia', (tester) async {
    await _pump(tester, [for (var i = 1; i <= 4; i++) _v(i, rating: 5.0 - i * 0.1)]);
    expect(_k('nav-featured'), findsOneWidget);
    final first = tester.getRect(_k('featured-podium-1'));
    final second = tester.getRect(_k('featured-podium-2'));
    final third = tester.getRect(_k('featured-podium-3'));
    expect(second.right, lessThan(first.left));
    expect(first.right, lessThan(third.left));
    expect(first.top, lessThan(second.top));
    expect(second.top, third.top);
    expect(first.bottom, second.bottom);
    expect(_inside('featured-podium-1', '#1'), isTrue);
    expect(_inside('featured-podium-1', 'Điểm đánh giá cao nhất'), isTrue);
  });

  for (final width in [320.0, 390.0, 760.0, 850.0, 1440.0]) {
    testWidgets('rộng ${width.toInt()}px không tràn bố cục, kể cả tên sân dài', (tester) async {
      await _pump(tester, [
        for (var i = 1; i <= 6; i++)
          _v(i).copyWith(name: 'Cụm Sân Pickleball Cầu Giấy Park Duy Tân Dịch Vọng Hậu $i', price: '320k - 650k/trận'),
      ], width: width);
      expect(_k('featured-podium-1'), findsOneWidget);
      if (realFont) expect(tester.takeException(), isNull);
    });
  }
}
