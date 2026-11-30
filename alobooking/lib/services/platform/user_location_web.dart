import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../log.dart';

/// Xin vị trí hiện tại qua trình duyệt. Trả về null nếu người dùng từ chối hoặc trình duyệt không lấy được vị trí.
Future<({double lat, double lng})?> requestUserLocation() async {
  final completer = Completer<({double lat, double lng})?>();
  try {
    web.window.navigator.geolocation.getCurrentPosition(
      (web.GeolocationPosition position) {
        completer.complete((lat: position.coords.latitude.toDouble(), lng: position.coords.longitude.toDouble()));
      }.toJS,
      (web.GeolocationPositionError error) {
        completer.complete(null);
      }.toJS,
      web.PositionOptions(enableHighAccuracy: false, timeout: 10000, maximumAge: 300000),
    );
  } catch (e) {
    logError('geolocation', e);
    return null;
  }
  return completer.future;
}
