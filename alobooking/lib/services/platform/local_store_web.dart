import 'package:web/web.dart' as web;

import '../log.dart';

/// Lưu vào localStorage của trình duyệt để mở lại app (hoặc tải lại trang) còn dùng được.
/// Mọi thao tác đều không ném lỗi: trình duyệt chặn lưu trữ hoặc đầy bộ nhớ thì app vẫn chạy, chỉ là không nhớ được.
String? readStoredText(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (e) {
    logError('localStorage.get', e);
    return null;
  }
}

void writeStoredText(String key, String value) {
  try {
    web.window.localStorage.setItem(key, value);
  } catch (e) {
    logError('localStorage.set', e);
  }
}

void removeStoredText(String key) {
  try {
    web.window.localStorage.removeItem(key);
  } catch (e) {
    logError('localStorage.remove', e);
  }
}
