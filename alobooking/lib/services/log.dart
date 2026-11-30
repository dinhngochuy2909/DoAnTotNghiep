import 'package:flutter/foundation.dart' show debugPrint;

/// Ghi lại lỗi mà một dịch vụ đã nuốt (trả về false hoặc danh sách rỗng), để khi gỡ lỗi còn biết nguyên nhân.
/// Không ghi dữ liệu người dùng: chỉ nơi xảy ra và nội dung lỗi.
void logError(String where, Object error) => debugPrint('[lỗi] $where: $error');
