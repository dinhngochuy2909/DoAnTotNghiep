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

  const VenueMapViewWidget({
    super.key,
    required this.venues,
    this.selectedType = 'all',
    this.onVenueSelected,
    this.onBookVenue,
    this.onFilterChanged,
    this.onUserLocated,
  });

  @override
  State<VenueMapViewWidget> createState() => _VenueMapViewWidgetState();
}

class _VenueMapViewWidgetState extends State<VenueMapViewWidget> {
  StreamSubscription? _messageSub;
  final String _viewId = 'alobooking-venue-map';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Menu hay hộp thoại đang mở đè lên: khung bản đồ phải nhường chuột, không thì nó nuốt cú bấm.
    final covered = !(ModalRoute.isCurrentOf(context) ?? true);
    final frame = web.document.getElementById('venue-map-frame') as web.HTMLElement?;
    frame?.style.pointerEvents = covered ? 'none' : 'auto';
  }

  @override
  void initState() {
    super.initState();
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

  void _sendVenuesToIframe() => _postToMap({'type': 'SET_VENUES', 'venues': widget.venues.map(_mapJson).toList()});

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

  void _sendFilterToIframe(String sport) => _postToMap({'type': 'FILTER_SPORT', 'sport': sport});

  @override
  void dispose() {
    _messageSub?.cancel();
    _onMapFrameLoaded = null;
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

/// Gửi một thông điệp sang trang bản đồ trong iframe (nếu đang hiện).
void _postToMap(Map<String, Object?> message) {
  try {
    final frame = web.document.getElementById('venue-map-frame');
    if (frame == null || !frame.isA<web.HTMLIFrameElement>()) return;
    (frame as web.HTMLIFrameElement).contentWindow?.postMessage(message.jsify(), '*'.toJS);
  } catch (e) {
    logError('map.post', e);
  }
}
