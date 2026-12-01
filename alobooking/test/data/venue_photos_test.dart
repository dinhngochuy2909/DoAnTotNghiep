import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alobooking/data/venue_photos.dart';
import 'package:alobooking/data/venues_data.dart';
import 'package:alobooking/models/venue.dart';
import 'package:alobooking/screens/venue_detail_screen.dart';

Venue _venue({String type = 'football', int id = 7, String image = ''}) => Venue(
      id: id,
      name: 'Sân thử nghiệm',
      type: type,
      district: 'Cầu Giấy',
      distance: '1.0km',
      address: '1 Phố Thử, Cầu Giấy, Hà Nội',
      hours: '06:00 – 23:00',
      tags: const [],
      rating: 4.5,
      price: '80k - 100k/h',
      lat: 21.03,
      lng: 105.8,
      image: image,
      logo: '',
    );

void main() {
  group('Kho ảnh minh họa', () {
    test('mỗi môn có nhiều ảnh, đều là đường dẫn https, không trùng nhau trong cùng môn', () {
      for (final sport in ['badminton', 'pickleball', 'tennis', 'basketball', 'football']) {
        final list = VenuePhotos.forSport(sport);
        expect(list.length, greaterThanOrEqualTo(15), reason: sport);
        expect(list.every((u) => u.startsWith('https://')), isTrue, reason: sport);
        expect(list.toSet().length, list.length, reason: '$sport có ảnh trùng');
      }
    });

    test('ảnh của môn này không lẫn sang môn khác (trừ khi cố ý dùng chung)', () {
      final seen = <String, String>{};
      for (final e in VenuePhotos.bySport.entries) {
        for (final u in e.value) {
          expect(seen.containsKey(u) && seen[u] != e.key, isFalse, reason: '$u dùng cho cả ${seen[u]} và ${e.key}');
          seen[u] = e.key;
        }
      }
    });

    test('chưa ghi thứ tự thì forVenue tính theo mã: ổn định, hai mã liền nhau có ảnh khác nhau', () {
      expect(VenuePhotos.forVenue('tennis', 5), VenuePhotos.forVenue('tennis', 5));
      for (final sport in VenuePhotos.bundled.keys) {
        for (final start in [0, 10000]) {
          for (var id = start; id < start + 400; id++) {
            expect(VenuePhotos.forVenue(sport, id), isNot(VenuePhotos.forVenue(sport, id + 1)), reason: '$sport: mã $id');
          }
        }
      }
    });

    test('gallery: ảnh chính đứng đầu, đủ số ảnh, cùng môn và không lặp', () {
      final main = VenuePhotos.forSport('basketball').first;
      final g = VenuePhotos.gallery('basketball', main, 3, count: 6);
      expect(g.first, main);
      expect(g.length, 6);
      expect(g.toSet().length, 6);
      expect(g.every(VenuePhotos.forSport('basketball').contains), isTrue);
    });

    test('gallery của sân chưa có ảnh vẫn đủ ảnh cùng môn', () {
      final g = VenuePhotos.gallery('football', '', 10, count: 4);
      expect(g.length, 4);
      expect(g.every(VenuePhotos.forSport('football').contains), isTrue);
    });

    test('isStock nhận ra ảnh Pexels/Unsplash, không nhận ảnh do chủ sân đăng', () {
      expect(VenuePhotos.isStock(VenuePhotos.forSport('tennis').first), isTrue);
      expect(VenuePhotos.isStock('https://example.com/san-cua-toi.jpg'), isFalse);
      expect(VenuePhotos.isStock('data:image/png;base64,AAAA'), isFalse);
      expect(VenuePhotos.isStock(''), isFalse);
    });
  });

  group('Venue.displayImage', () {
    test('môn chưa có bộ ảnh riêng thì dùng ảnh kho có nhãn; sân có ảnh thật giữ ảnh thật', () {
      final none = _venue(type: 'volleyball', id: 12);
      expect(none.displayImage, VenuePhotos.forVenue('volleyball', 12));
      expect(VenuePhotos.isStock(none.displayImage), isTrue);
      expect(none.hasStockImage, isTrue);

      final own = _venue(image: 'https://example.com/san-cua-toi.jpg');
      expect(own.displayImage, 'https://example.com/san-cua-toi.jpg');
      expect(own.hasStockImage, isFalse);
    });
  });

  group('Bộ ảnh sân đóng gói', () {
    test('cả năm môn đều có bộ ảnh; tệp nào khai trong mã cũng có thật, đúng thư mục môn và không trùng', () {
      expect(VenuePhotos.bundled.keys.toSet(), {'badminton', 'football', 'pickleball', 'tennis', 'basketball'});
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final entry in VenuePhotos.bundled.entries) {
        expect(entry.value.toSet().length, entry.value.length, reason: entry.key);
        expect(pubspec, contains('- assets/venues/${entry.key}/'));
        for (final path in entry.value) {
          expect(path, startsWith('assets/venues/${entry.key}/'));
          expect(File(path).existsSync(), isTrue, reason: path);
        }
      }
    });

    test('cụm cầu lông chưa có ảnh riêng dùng bộ này, kể cả khi đang lưu ảnh kho; không gắn nhãn ảnh minh họa', () {
      for (final image in ['', VenuePhotos.forSport('badminton').first]) {
        final v = _venue(type: 'badminton', id: 3, image: image);
        expect(VenuePhotos.bundled['badminton'], contains(v.displayImage), reason: image);
        expect(v.hasStockImage, isFalse);
      }
      expect(VenuePhotos.gallery('badminton', VenuePhotos.forVenue('badminton', 3), 3, count: 6).every(VenuePhotos.isBundled), isTrue);
    });

    test('đã ghi thứ tự thì các sân cùng môn đứng gần nhau không trùng ảnh, dù mã thưa hay liền nhau', () {
      addTearDown(() => VenuePhotos.rememberOrder([]));
      for (final sport in VenuePhotos.bundled.keys) {
        final count = VenuePhotos.bundled[sport]!.length;
        // giống dữ liệu thật: đoạn đầu mã thưa (dữ liệu mẫu), đoạn sau mã liền nhau (dữ liệu nhập thêm)
        final ids = [for (final v in sampleVenues) if (v.type == sport) v.id, for (var i = 1000; i < 1100; i++) i]..sort();
        VenuePhotos.rememberOrder([for (final id in ids.reversed) (sport, id)]);
        final photos = [for (final id in ids) VenuePhotos.forVenue(sport, id)];
        for (var start = 0; start + count <= photos.length; start++) {
          expect(photos.sublist(start, start + count).toSet(), hasLength(count), reason: '$sport: từ sân thứ $start');
        }
      }
    });

    test('mỗi môn đánh thứ tự riêng', () {
      addTearDown(() => VenuePhotos.rememberOrder([]));
      VenuePhotos.rememberOrder([('tennis', 40), ('badminton', 7), ('tennis', 9), ('badminton', 300)]);
      expect(VenuePhotos.forVenue('tennis', 9), VenuePhotos.bundled['tennis']![0]);
      expect(VenuePhotos.forVenue('tennis', 40), VenuePhotos.bundled['tennis']![1]);
      expect(VenuePhotos.forVenue('badminton', 300), VenuePhotos.bundled['badminton']![1]);
    });

    test('cụm của năm môn đang lưu ảnh kho hoặc chưa có ảnh đều dùng bộ ảnh đóng gói', () {
      for (final sport in VenuePhotos.bundled.keys) {
        for (final image in ['', VenuePhotos.forSport(sport).first]) {
          final v = _venue(type: sport, id: 3, image: image);
          expect(VenuePhotos.bundled[sport], contains(v.displayImage), reason: '$sport $image');
          expect(v.hasStockImage, isFalse, reason: sport);
        }
      }
    });

    test('ảnh do chủ sân đăng được giữ nguyên', () {
      for (final image in ['https://example.com/san-cua-toi.jpg', 'data:image/png;base64,AAAA']) {
        expect(_venue(type: 'tennis', image: image).displayImage, image);
      }
    });
  });

  group('Trang chi tiết sân', () {
    testWidgets('sân dùng ảnh minh họa có nhãn "Ảnh minh họa"; sân có ảnh thật thì không', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(home: VenueDetailScreen(venue: _venue(type: 'volleyball'))));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('stock-image-badge')), findsOneWidget);

      await tester.pumpWidget(MaterialApp(
        home: VenueDetailScreen(venue: _venue(image: 'https://example.com/san-cua-toi.jpg')),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('stock-image-badge')), findsNothing);
    });
  });
}
