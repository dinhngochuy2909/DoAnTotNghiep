import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../data/venue_photos.dart';
import '../models/venue.dart';
import '../services/log.dart';
import '../services/platform/local_store.dart';

bool _isViewRegistered = false;

/// Được gọi khi trang bản đồ (iframe) tải xong, để gửi danh sách sân sang ngay.
void Function()? _onMapFrameLoaded;

/// Các bản đồ đang mở, mới nhất ở cuối. Bản đồ có thể mở chồng lên bản đồ khác (bản đồ → Đặt sân → Xem bản đồ):
/// bản dưới vẫn còn trong cây giao diện và iframe của nó vẫn nằm trong trang (chỉ bị ẩn), nên chỉ bản mới nhất được
/// nhận và gửi thông điệp; không thì lệnh phóng tới sân rơi vào iframe đang ẩn, và mọi bản cùng xử lý một cú bấm trên thẻ sân.
final List<_VenueMapViewWidgetState> _liveMaps = [];

/// Chỉ gửi sang bản đồ những trường cần thiết (nhẹ hơn nhiều so với toJson đầy đủ, nhất là khi sân có ảnh dạng base64).
Map<String, dynamic> _mapJson(Venue v) => {
      'id': v.id,
      'name': v.name,
      'type': v.type,
      'district': v.district,
      'address': v.address,
      'hours': v.hours,
      'price': v.price,
      'rating': v.rating,
      'lat': v.lat,
      'lng': v.lng,
      // ảnh đóng gói được web phục vụ dưới thư mục assets/; ảnh dạng base64 không đưa sang bản đồ
      'image': v.displayImage.startsWith('http')
          ? v.displayImage
          : (VenuePhotos.isBundled(v.displayImage) ? 'assets/${v.displayImage}' : ''),
    };

class VenueMapViewWidget extends StatefulWidget {
  final List<Venue> venues;
  final String selectedType;
  final Function(int venueId)? onVenueSelected;
  final Function(int venueId)? onBookVenue;
  final Function(String sport)? onFilterChanged;
  final Function(double lat, double lng)? onUserLocated;

  /// Sân cần phóng tới ngay khi bản đồ mở (ví dụ khách bấm "Xem bản đồ" ở màn đặt sân); null = không phóng.
  final int? initialFocusVenueId;

  /// Sau khi phóng tới sân, bản đồ còn vẽ đường từ vị trí của khách tới sân (khách bấm "Chỉ đường").
  final bool initialRoute;

  const VenueMapViewWidget({
    super.key,
    required this.venues,
    this.selectedType = 'all',
    this.onVenueSelected,
    this.onBookVenue,
    this.onFilterChanged,
    this.onUserLocated,
    this.initialFocusVenueId,
    this.initialRoute = false,
  });

  @override
  State<VenueMapViewWidget> createState() => _VenueMapViewWidgetState();
}

class _VenueMapViewWidgetState extends State<VenueMapViewWidget> {
  StreamSubscription? _messageSub;
  final String _viewId = 'alobooking-venue-map';

  /// Sân còn chờ phóng tới (đặt về null sau khi đã gửi lệnh).
  int? _pendingFocus;
  Timer? _focusTimer;

  /// Chờ sau lần gửi danh sách sân cuối cùng rồi mới phóng: trang bản đồ vẽ lại toàn bộ ghim mỗi lần nhận danh sách,
  /// việc đó đóng thẻ sân đang mở, nên lệnh phóng gửi quá sớm sẽ bị xóa mất.
  static const _focusDelay = Duration(milliseconds: 500);

  bool get _isNewest => _liveMaps.isNotEmpty && identical(_liveMaps.last, this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isNewest) return;
    // Menu hay hộp thoại đang mở đè lên: khung bản đồ phải nhường chuột, không thì nó nuốt cú bấm.
    final covered = !(ModalRoute.isCurrentOf(context) ?? true);
    _activeFrame()?.style.pointerEvents = covered ? 'none' : 'auto';
  }

  @override
  void initState() {
    super.initState();
    _liveMaps.add(this);
    _pendingFocus = widget.initialFocusVenueId;
    _registerView();
    _saveVenuesToLocalStorage();
    _listenToMapMessages();
    _onMapFrameLoaded = _sendVenuesToIframe;
  }

  void _registerView() {
    if (!_isViewRegistered) {
      ui_web.platformViewRegistry.registerViewFactory(
        _viewId,
        (int id) {
          final iframe = web.HTMLIFrameElement()
            ..src = 'map.html'
            ..id = 'venue-map-frame'
            ..allow = 'geolocation *; fullscreen *';
          iframe.style
            ..border = 'none'
            ..width = '100%'
            ..height = '100%';
          // Trước đây không bao giờ gửi danh sách sân sang trang bản đồ, nên bản đồ chỉ hiện sân mẫu cố định
          iframe.onLoad.listen((_) => _onMapFrameLoaded?.call());
          return iframe;
        },
      );
      _isViewRegistered = true;
    }
  }

  void _saveVenuesToLocalStorage() {
    writeStoredText('alobooking_venues', jsonEncode(widget.venues.map(_mapJson).toList()));
  }

  void _listenToMapMessages() {
    _messageSub = web.window.onMessage.listen((web.MessageEvent event) {
      if (!_isNewest) return;
      final data = event.data.dartify();
      if (data is! Map) return;

      try {
        final type = data['type'];
        if (type == 'VENUE_SELECTED') {
          final venueId = data['venueId'];
          if (venueId != null && widget.onVenueSelected != null) {
            widget.onVenueSelected!((venueId as num).toInt());
          }
        } else if (type == 'BOOK_VENUE') {
          final venueId = data['venueId'];
          if (venueId != null && widget.onBookVenue != null) {
            widget.onBookVenue!((venueId as num).toInt());
          }
        } else if (type == 'FILTER_CHANGED') {
          final sport = data['sport'];
          if (sport != null && widget.onFilterChanged != null) {
            widget.onFilterChanged!(sport as String);
          }
        } else if (type == 'REQUEST_VENUES') {
          _sendVenuesToIframe();
        } else if (type == 'USER_LOCATED') {
          final lat = (data['lat'] as num?)?.toDouble();
          final lng = (data['lng'] as num?)?.toDouble();
          if (lat != null && lng != null && widget.onUserLocated != null) {
            widget.onUserLocated!(lat, lng);
          }
        }
      } catch (e) {
        logError('map.message', e);
      }
    });
  }

  void _sendVenuesToIframe() {
    if (!_isNewest) return;
    _postToMap({'type': 'SET_VENUES', 'venues': widget.venues.map(_mapJson).toList()});
    _scheduleFocus();
  }

  /// Hẹn phóng tới sân cần xem. Chỉ hẹn khi sân đó đã có trong danh sách vừa gửi (danh sách rỗng lúc đang tải thì chờ lần gửi sau).
  void _scheduleFocus() {
    final id = _pendingFocus;
    if (id == null || !widget.venues.any((v) => v.id == id)) return;
    _focusTimer?.cancel();
    _focusTimer = Timer(_focusDelay, () {
      _pendingFocus = null;
      focusMapVenue(id);
      // Phóng tới sân trước để lỡ không lấy được vị trí của khách thì vẫn thấy sân; có vị trí thì đường đi thay chỗ
      if (widget.initialRoute) routeToMapVenue(id);
    });
  }

  @override
  void didUpdateWidget(covariant VenueMapViewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.venues, widget.venues) || oldWidget.venues.length != widget.venues.length) {
      // Danh sách sân thay đổi (vừa tải xong, thêm/sửa sân): cập nhật lại ghim trên bản đồ
      _saveVenuesToLocalStorage();
      _sendVenuesToIframe();
    }
    if (oldWidget.selectedType != widget.selectedType) {
      _sendFilterToIframe(widget.selectedType);
    }
  }

  void _sendFilterToIframe(String sport) {
    if (_isNewest) _postToMap({'type': 'FILTER_SPORT', 'sport': sport});
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _messageSub?.cancel();
    _liveMaps.remove(this);
    // Bản đồ bên dưới (nếu có) lại là bản mới nhất
    _onMapFrameLoaded = _liveMaps.isEmpty ? null : _liveMaps.last._sendVenuesToIframe;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewId);
  }
}

void openMapInNewTab() {
  web.window.open('map.html', '_blank');
}

void triggerLocateUser() => _postToMap({'type': 'LOCATE_USER'});

/// Phóng tới ghim của một sân và mở thẻ của sân đó.
void focusMapVenue(int venueId) => _postToMap({'type': 'FOCUS_VENUE', 'venueId': venueId});

/// Bảo bản đồ vẽ đường từ vị trí của khách tới sân và hiện số km (như khi khách bấm "Chỉ đường" trên thẻ sân).
void routeToMapVenue(int venueId) => _postToMap({'type': 'ROUTE_TO_VENUE', 'venueId': venueId});

/// Khung bản đồ đang hiện. Khi nhiều bản đồ xếp chồng thì trong trang có nhiều iframe cùng mã: lấy khung hiện
/// cuối cùng (bản mới nhất), không có khung nào hiện thì lấy khung cuối cùng.
web.HTMLIFrameElement? _activeFrame() {
  final all = web.document.querySelectorAll('#venue-map-frame');
  web.HTMLIFrameElement? last;
  web.HTMLIFrameElement? lastVisible;
  for (var i = 0; i < all.length; i++) {
    final node = all.item(i);
    if (node == null || !node.isA<web.HTMLIFrameElement>()) continue;
    final frame = node as web.HTMLIFrameElement;
    last = frame;
    if (frame.offsetWidth > 0) lastVisible = frame;
  }
  return lastVisible ?? last;
}

/// Gửi một thông điệp sang trang bản đồ trong iframe (nếu đang hiện).
void _postToMap(Map<String, Object?> message) {
  try {
    _activeFrame()?.contentWindow?.postMessage(message.jsify(), '*'.toJS);
  } catch (e) {
    logError('map.post', e);
  }
}
