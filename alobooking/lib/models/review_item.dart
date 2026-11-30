/// Đánh giá của khách đã chơi tại một sân.
class ReviewItem {
  final String id;
  final int venueId;
  final String userId;
  final String userName;
  final int stars; // 1..5
  final String comment;
  final DateTime createdAt;

  /// Đơn đã chơi dùng để viết đánh giá; cũng là mã tài liệu nên mỗi đơn chỉ đánh giá được một lần.
  final String bookingId;

  ReviewItem({
    required this.id,
    required this.venueId,
    required this.userId,
    required this.userName,
    required this.stars,
    required this.comment,
    DateTime? createdAt,
    this.bookingId = '',
  }) : createdAt = createdAt ?? DateTime.now();

  factory ReviewItem.fromFirestoreFields(String docId, Map<String, dynamic> f) {
    String v(String k) => (f[k]?['stringValue'] ?? '').toString();
    int n(String k) => int.tryParse((f[k]?['integerValue'] ?? f[k]?['stringValue'] ?? '0').toString()) ?? 0;
    return ReviewItem(
      id: docId,
      venueId: n('venueId'),
      userId: v('userId'),
      userName: v('userName'),
      stars: n('stars').clamp(1, 5),
      comment: v('comment'),
      createdAt: DateTime.tryParse(v('createdAt')) ?? DateTime.now(),
      bookingId: v('bookingId'),
    );
  }

  Map<String, dynamic> toFirestoreFields() => {
        if (bookingId.isNotEmpty) 'bookingId': {'stringValue': bookingId},
        'venueId': {'integerValue': venueId.toString()},
        'userId': {'stringValue': userId},
        'userName': {'stringValue': userName},
        'stars': {'integerValue': stars.toString()},
        'comment': {'stringValue': comment},
        'createdAt': {'stringValue': createdAt.toIso8601String()},
      };
}
