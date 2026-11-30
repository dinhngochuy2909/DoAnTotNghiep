// Các thao tác ghi còn lại của quản trị viên và chủ sân, chạy qua luật bảo mật thật trên bộ mô phỏng.
// Tự bỏ qua khi không chạy với bộ mô phỏng (xem cách chạy ở emulator_flow_test.dart).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:alobooking/models/customer.dart';
import 'package:alobooking/models/news_post.dart';
import 'package:alobooking/models/payment.dart';
import 'package:alobooking/models/venue.dart';
import 'package:alobooking/services/auth_service.dart';
import 'package:alobooking/services/booking_slots.dart';
import 'package:alobooking/services/firebase_config.dart';
import 'package:alobooking/services/firestore_service.dart';
import 'package:alobooking/services/venue_cache.dart';

const _password = 'matkhau-thu-123';
const _seed = {'Authorization': 'Bearer owner', 'Content-Type': 'application/json'};

Future<String> _account(String email, String role) async {
  AuthService.logout();
  final made = await AuthService.register(fullName: role, email: email, phone: '0900', password: _password);
  expect(made.success, isTrue, reason: made.message);
  final uid = AuthService.currentUser!.uid;
  final res = await http.patch(Uri.parse('${FirebaseConfig.firestoreUrl}/users/$uid?updateMask.fieldPaths=role'),
      headers: _seed, body: jsonEncode({'fields': {'role': {'stringValue': role}}}));
  expect(res.statusCode, 200);
  AuthService.logout();
  return uid;
}

Future<void> _login(String email) async {
  AuthService.logout();
  expect((await AuthService.login(email: email, password: _password)).success, isTrue, reason: email);
}

Venue _venue(int id, String ownerId, {String status = 'approved'}) => Venue(
      id: id, name: 'Sân Quản Trị $id', type: 'badminton', district: 'Cầu Giấy', distance: '1km', address: 'Hà Nội',
      hours: '05:00 – 23:00', tags: const [], rating: 4.5, price: '80k - 100k/h', lat: 21, lng: 105, image: '', logo: '',
      ownerId: ownerId, approvalStatus: status,
    );

void main() {
  final onEmulator = FirebaseConfig.firestoreUrl.startsWith('http://');

  test('quản trị viên và chủ sân: các thao tác ghi còn lại đều được luật cho phép', () async {
    final host = Uri.parse(FirebaseConfig.firestoreUrl).host;
    final project = FirebaseConfig.projectId;
    expect(project, startsWith('demo-'));
    await http.delete(Uri.parse('http://$host:8080/emulator/v1/projects/$project/databases/(default)/documents'));
    await http.delete(Uri.parse('http://$host:9099/emulator/v1/projects/$project/accounts'));
    VenueCache.clear();
    await _account('qt@thu.vn', 'admin');
    final ownerId = await _account('cs@thu.vn', 'owner');
    final customerId = await _account('kh@thu.vn', 'customer');

    // Sân hệ thống nhập từ dữ liệu mở: không có trường ownerId
    final legacy = await http.patch(Uri.parse('${FirebaseConfig.firestoreUrl}/venues/50'),
        headers: _seed,
        body: jsonEncode({'fields': {'id': {'integerValue': '50'}, 'name': {'stringValue': 'Sân Thiếu Chủ'}, 'price': {'stringValue': '80k - 100k/h'}}}));
    expect(legacy.statusCode, 200);
    final noOwner = _venue(50, 'admin_super_01').copyWith(name: 'Sân Thiếu Chủ'); // ứng dụng mặc định chủ như vậy khi thiếu trường
    await _login('kh@thu.vn');
    expect(
        await FirestoreService.createBooking(
            id: 'BK-500001', customer: 'Khách', phone: '0900', venueName: noOwner.name, venueId: 50, ownerId: noOwner.ownerId,
            userId: customerId, field: 'Sân 1', time: '10:00 - 11:00', date: '01/12/2030', amount: '80.000đ'),
        isTrue,
        reason: 'khách đặt được sân không có trường chủ sân');

    // Chủ sân đặt hộ ngay tại sân mình, đăng rồi xóa sân của mình
    await _login('cs@thu.vn');
    final mine = _venue(51, ownerId, status: 'pending');
    expect(await FirestoreService.addVenue(mine), isTrue);
    expect(
        await FirestoreService.createBooking(
            id: 'BK-500002', customer: 'Chủ', phone: '0900', venueName: mine.name, venueId: 51, ownerId: ownerId,
            userId: ownerId, field: 'Sân 1', time: '11:00 - 12:00', date: '01/12/2030', amount: '80.000đ'),
        isTrue);
    expect(await FirestoreService.confirmBooking('BK-500002'), isTrue);
    expect(await FirestoreService.updateBookingStatus('BK-500002', 'Hoàn thành'), isTrue);
    expect(await FirestoreService.deleteVenue(51), isTrue);

    // Quản trị viên: đơn tại quầy (đã nhận tiền), duyệt và hủy đơn sân hệ thống, sổ thu, tin tức, khách hàng, sân
    await _login('qt@thu.vn');
    expect(
        await FirestoreService.createBooking(
            id: 'BK-500003', customer: 'Khách quầy', phone: '0911', venueName: noOwner.name, venueId: 50,
            ownerId: noOwner.ownerId, field: 'Sân 2', time: '10:00 - 11:00', date: '01/12/2030', amount: '80.000đ',
            status: 'Đã xác nhận', paid: true),
        isTrue);
    expect(await FirestoreService.updateBookingStatus('BK-500001', 'Đã hủy'), isTrue);
    expect(await BookingSlots.bookedSlots(noOwner, DateTime(2030, 12, 1), 8), hasLength(1), reason: 'ô của đơn đã hủy trống lại');
    expect(
        await FirestoreService.addPayment(PaymentItem(
            id: 'PAY-TAY', bookingId: 'BK-500003', customer: 'Khách quầy', amount: '80.000đ', method: 'Tiền mặt',
            time: 'x', status: 'Thành công', bankRef: '')),
        isTrue);
    expect(await FirestoreService.updatePaymentStatus('PAY-TAY', 'Đã hoàn tiền'), isTrue);

    final post = NewsPost.tryFromFirestoreFields('n1', {
      'title': {'stringValue': 'Tin thử'},
      'createdAt': {'stringValue': '2030-01-01T00:00:00'},
    })!;
    expect(await FirestoreService.addNews(post), isTrue);
    expect(await FirestoreService.updateNews(post), isTrue);
    expect(await FirestoreService.deleteNews('n1'), isTrue);

    final customer = CustomerItem(id: 'KH-QUAY', name: 'Khách quầy', phone: '0911', email: '', joinDate: '');
    expect(await FirestoreService.addCustomer(customer), isTrue);
    expect(await FirestoreService.updateCustomer(customer..phone = '0922'), isTrue);
    expect(await FirestoreService.deleteCustomer('KH-QUAY'), isTrue);

    expect(await FirestoreService.updateVenue(noOwner.copyWith(address: 'Địa chỉ mới')), isTrue);
    expect(await FirestoreService.deleteVenue(50), isTrue);
  }, skip: onEmulator ? false : 'Cần chạy với bộ mô phỏng Firebase', timeout: const Timeout(Duration(minutes: 3)));
}
