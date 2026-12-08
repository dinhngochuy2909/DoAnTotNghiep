import '../models/booking_item.dart';
import 'booking_slots.dart';

/// Trạng thái một đơn của khách, dùng để lọc và gắn nhãn.
enum BookingState { pending, upcoming, completed, cancelled }

/// Giờ bắt đầu của ca sớm nhất trong đơn; null khi ngày không đọc được.
DateTime? bookingStart(BookingItem b) {
  final d = BookingSlots.parseDate(b.date);
  if (d == null) return null;
  final r = BookingSlots.parseRanges(b.time);
  final m = r.isEmpty ? 0 : r.map((x) => x.$1).reduce((a, b) => a < b ? a : b);
  return DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
}

/// Giờ kết thúc của đơn; đơn không ghi giờ thì tính hết ngày.
DateTime? bookingEnd(BookingItem b) {
  final d = BookingSlots.parseDate(b.date);
  if (d == null) return null;
  final r = BookingSlots.parseRanges(b.time);
  final m = r.isEmpty ? 24 * 60 : r.last.$2;
  return DateTime(d.year, d.month, d.day).add(Duration(minutes: m));
}

BookingState bookingState(BookingItem b) {
  if (BookingSlots.isCancelled(b.status)) return BookingState.cancelled;
  final st = b.status.toLowerCase();
  final end = bookingEnd(b);
  if (st.contains('hoàn thành') || (end != null && end.isBefore(DateTime.now()))) return BookingState.completed;
  if (st.contains('chờ')) return BookingState.pending;
  return BookingState.upcoming;
}
