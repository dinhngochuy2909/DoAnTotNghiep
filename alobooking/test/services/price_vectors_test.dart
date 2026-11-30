// Cùng bộ ví dụ với sepay-webhook/test/worker.test.mjs: app tính tiền và máy nhận kiểm tiền phải khớp nhau.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:alobooking/models/venue.dart';
import 'package:alobooking/services/booking_slots.dart';

void main() {
  final cases = (jsonDecode(File('test/data/price_vectors.json').readAsStringSync())['cases'] as List).cast<Map<String, dynamic>>();

  test('số tiền app tính khớp bộ ví dụ dùng chung', () {
    for (final c in cases) {
      final venue = Venue(
          id: 1, name: 'A', type: 'badminton', district: '', distance: '', address: '', hours: '', tags: const [],
          rating: 0, price: c['price'] as String, lat: 0, lng: 0, image: '', logo: '');
      final hours = BookingSlots.occupiedHours(c['time'] as String);
      expect(hours.fold<int>(0, (sum, h) => sum + BookingSlots.priceForHour(venue, h)), c['amount'], reason: '${c['price']} ${c['time']}');
    }
  });

  test('khoảng giá đọc đúng thứ tự, chuỗi không phải khoảng giá thì null', () {
    expect(Venue.parsePriceRange('160k - 80k/h'), (80, 160));
    expect(Venue.parsePriceRange('Liên hệ'), isNull);
  });
}
