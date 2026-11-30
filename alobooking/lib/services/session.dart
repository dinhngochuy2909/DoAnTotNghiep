import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import 'firebase_config.dart';
import 'log.dart';
import 'platform/local_store.dart';

/// Token đăng nhập của Firebase Authentication. ID token chỉ giữ trong bộ nhớ; refresh token được lưu ở trình
/// duyệt (như SDK Firebase vẫn làm) để tải lại trang không phải đăng nhập lại. Đăng xuất thì xóa.
///
/// Mọi yêu cầu tới Firestore gắn token này qua [headers] để luật bảo mật biết người gọi là ai.
class Session {
  Session._();

  static const _storeKey = 'alobooking_refresh_token';

  static String? _idToken;
  static String? _refreshToken;
  static DateTime _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);

  static bool get hasToken => _idToken != null;

  static void set({required String idToken, required String refreshToken, required int expiresInSeconds}) {
    _idToken = idToken;
    _refreshToken = refreshToken;
    _expiresAt = DateTime.now().add(Duration(seconds: expiresInSeconds));
    writeStoredText(_storeKey, refreshToken);
  }

  static void clear() {
    _idToken = null;
    _refreshToken = null;
    removeStoredText(_storeKey);
  }

  /// Khôi phục phiên đã nhớ. Trả về uid, hoặc null nếu chưa từng đăng nhập hay token không còn dùng được.
  static Future<String?> restore() async {
    final saved = readStoredText(_storeKey);
    if (saved == null || saved.isEmpty) return null;
    _refreshToken = saved;
    final uid = await _refresh();
    if (uid == null) {
      _idToken = null;
      _refreshToken = null;
    }
    return uid;
  }

  /// Header cho một yêu cầu: kèm `Authorization` nếu đã đăng nhập, `Content-Type` nếu có thân JSON.
  static Future<Map<String, String>> headers({bool json = false}) async {
    // Token sống 1 giờ: còn dưới 1 phút thì đổi token mới trước khi gọi.
    if (_refreshToken != null && DateTime.now().isAfter(_expiresAt.subtract(const Duration(minutes: 1)))) {
      await _refresh();
    }
    return {
      if (json) 'Content-Type': 'application/json',
      if (_idToken != null) 'Authorization': 'Bearer $_idToken',
    };
  }

  /// Đổi refresh token lấy ID token mới; trả về uid nếu được.
  static Future<String?> _refresh() async {
    try {
      final res = await http.post(
        Uri.parse('${FirebaseConfig.tokenUrl}?key=${FirebaseConfig.apiKey}'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: 'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(_refreshToken!)}',
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        set(
          idToken: data['id_token'] as String,
          refreshToken: data['refresh_token'] as String,
          expiresInSeconds: int.tryParse('${data['expires_in']}') ?? 3600,
        );
        return '${data['user_id']}';
      }
      // Token bị thu hồi (đổi mật khẩu, tài khoản bị khóa): quên luôn
      if (res.statusCode == 400) removeStoredText(_storeKey);
    } catch (e) {
      // Mất mạng: giữ token cũ, yêu cầu tiếp theo sẽ thử lại.
      logError('Session.refresh', e);
    }
    return null;
  }

  /// Giả lập tải lại trang: quên token trong bộ nhớ, giữ phần đã lưu.
  @visibleForTesting
  static void forgetMemoryForTest() {
    _idToken = null;
    _refreshToken = null;
  }

  @visibleForTesting
  static String? get idTokenForTest => _idToken;
}
