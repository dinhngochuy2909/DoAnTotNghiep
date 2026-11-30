/// Một đơn đặt sân (collection `bookings`) hoặc một dòng lịch bận (collection `slots`).
class BookingItem {
  final String id;
  final String customer;
  final String phone;
  final String venueName;
  final String field;
  final String time;
  final String date;
  final String amount;
  String status;
  final String paymentMethod;
  final DateTime createdAt;

  /// uid tài khoản đã đặt (rỗng với đơn cũ hoặc đơn tại quầy)
  final String userId;

  /// uid chủ sân được đặt và mã sân; luật bảo mật dựa vào hai trường này.
  final String ownerId;
  final int venueId;

  BookingItem({
    required this.id,
    required this.customer,
    required this.phone,
    required this.venueName,
    required this.field,
    required this.time,
    required this.date,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    DateTime? createdAt,
    this.userId = '',
    this.ownerId = '',
    this.venueId = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Một dòng lịch bận công khai (collection `slots`): không có tên, số điện thoại hay số tiền.
  factory BookingItem.fromSlot(String docId, Map<String, dynamic> fields) {
    String v(String k) => (fields[k]?['stringValue'] ?? '').toString();
    return BookingItem(
      id: docId,
      customer: '',
      phone: '',
      amount: '',
      venueName: v('venueName'),
      field: v('field'),
      time: v('time'),
      date: v('date'),
      status: v('status'),
      paymentMethod: v('paymentMethod'),
      createdAt: DateTime.tryParse(v('createdAt')),
      venueId: int.tryParse((fields['venueId']?['integerValue'] ?? '0').toString()) ?? 0,
    );
  }

  /// Đơn này có phải của tài khoản (uid, số điện thoại, tên) không.
  /// Ưu tiên uid; đơn cũ chưa có uid thì khớp theo số điện thoại, thiếu số thì khớp theo tên.
  bool belongsTo({required String uid, required String phone, required String name}) {
    if (userId.isNotEmpty) return userId == uid;
    String digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');
    final up = digits(phone), bp = digits(this.phone);
    if (up.isNotEmpty && bp.isNotEmpty) return up == bp;
    return customer.trim().toLowerCase() == name.trim().toLowerCase();
  }

  factory BookingItem.fromFirestoreFields(String docId, Map<String, dynamic> fields) {
    return BookingItem(
      id: fields['id']?['stringValue'] ?? docId,
      customer: fields['customer']?['stringValue'] ?? 'Khách đặt sân',
      phone: fields['phone']?['stringValue'] ?? '090xxxxxxx',
      venueName: fields['venueName']?['stringValue'] ?? 'Sân Thể Thao',
      field: fields['field']?['stringValue'] ?? 'Sân tiêu chuẩn',
      time: fields['time']?['stringValue'] ?? '18:00 - 19:30',
      date: fields['date']?['stringValue'] ?? '31/10/2026',
      amount: fields['amount']?['stringValue'] ?? '200,000đ',
      status: fields['status']?['stringValue'] ?? 'Chờ xác nhận',
      paymentMethod: fields['paymentMethod']?['stringValue'] ?? 'Chuyển khoản QR',
      createdAt: DateTime.tryParse(fields['createdAt']?['stringValue'] ?? '') ?? DateTime.now(),
      userId: fields['userId']?['stringValue'] ?? '',
      ownerId: fields['ownerId']?['stringValue'] ?? '',
      venueId: int.tryParse((fields['venueId']?['integerValue'] ?? '0').toString()) ?? 0,
    );
  }
}
