// Lưu chữ lâu dài theo khóa: localStorage trên web, bộ nhớ tạm khi không chạy trên web (và khi kiểm thử).
export 'local_store_stub.dart' if (dart.library.js_interop) 'local_store_web.dart';
