import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/venue.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/venue_image_view.dart';
import '../widgets/web_map_view.dart';
import 'visual_booking_screen.dart';

/// Màn hình BẢN ĐỒ — hiển thị sân trên bản đồ OpenStreetMap & định vị GPS người dùng
class MapScreen extends StatefulWidget {
  final List<Venue> venues;

  /// Sân cần xem ngay khi mở (khách bấm "Xem bản đồ" ở màn đặt sân hay chi tiết sân): sân đó được chọn sẵn,
  /// đứng đầu danh sách, còn bản đồ phóng tới ghim và mở thẻ sân. Null = mở bản đồ như bình thường.
  final int? focusVenueId;

  /// Khách bấm "Chỉ đường": ngoài việc phóng tới sân, bản đồ lấy vị trí của khách và vẽ đường tới sân.
  /// Chỉ có nghĩa khi có [focusVenueId].
  final bool startRoute;

  const MapScreen({super.key, required this.venues, this.focusVenueId, this.startRoute = false});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _typeFilters = [
    ('all', 'Tất cả', Icons.apps_rounded),
    ('badminton', 'Cầu lông', Icons.sports),
    ('pickleball', 'Pickleball', Icons.sports_tennis),
    ('football', 'Bóng đá', Icons.sports_soccer),
    ('tennis', 'Tennis', Icons.sports_tennis),
    ('basketball', 'Bóng rổ', Icons.sports_basketball),
  ];

  static const _sorts = [
    ('best', 'Phù hợp nhất'),
    ('near', 'Gần tôi nhất'),
    ('priceAsc', 'Giá thấp đến cao'),
    ('rating', 'Đánh giá cao'),
  ];

  final _searchController = TextEditingController();
  Venue? _selectedVenue;
  String _selectedType = 'all';
  String _query = '';
  String? _district;
  String _sort = 'best';
  bool _isFullScreenMap = false;
  double? _userLat;
  double? _userLng;

  /// Sân gửi sang bản đồ (đã lọc theo từ khóa và quận). Chỉ tính lại khi bộ lọc đổi: bản đồ vẽ lại ghim mỗi
  /// khi nhận một danh sách khác, kéo theo đóng thẻ sân đang mở.
  late List<Venue> _mapVenues = widget.venues;

  @override
  void initState() {
    super.initState();
    final id = widget.focusVenueId;
    if (id != null) _selectedVenue = widget.venues.where((v) => v.id == id).firstOrNull;
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.venues, widget.venues)) _refreshMapVenues();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refreshMapVenues() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty && _district == null) {
      _mapVenues = widget.venues;
      return;
    }
    _mapVenues = widget.venues.where((v) {
      if (_district != null && v.district != _district) return false;
      return q.isEmpty ||
          v.name.toLowerCase().contains(q) ||
          v.address.toLowerCase().contains(q) ||
          v.district.toLowerCase().contains(q);
    }).toList();
  }

  double _distanceKm(Venue v) {
    const p = 0.017453292519943295;
    final a = 0.5 -
        math.cos((v.lat - _userLat!) * p) / 2 +
        math.cos(_userLat! * p) * math.cos(v.lat * p) * (1 - math.cos((v.lng - _userLng!) * p)) / 2;
    return 12742 * math.asin(math.sqrt(a));
  }

  String _formatDistance(double km) => km < 1.0 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

  /// Danh sách bên cạnh bản đồ: lọc theo môn rồi sắp theo lựa chọn.
  List<Venue> get _listVenues {
    final list = _selectedType == 'all' ? [..._mapVenues] : _mapVenues.where((v) => v.type == _selectedType).toList();
    switch (_sort) {
      case 'near':
        if (_userLat != null) list.sort((a, b) => _distanceKm(a).compareTo(_distanceKm(b)));
      case 'priceAsc':
        int low(Venue v) => Venue.parsePriceRange(v.price)?.$1 ?? 1 << 30;
        list.sort((a, b) => low(a).compareTo(low(b)));
      case 'rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    // Sân khách đang muốn xem đứng đầu danh sách (khi chưa chọn cách sắp xếp khác)
    final focus = widget.focusVenueId;
    if (focus != null && _sort == 'best') {
      final i = list.indexWhere((v) => v.id == focus);
      if (i > 0) list.insert(0, list.removeAt(i));
    }
    return list;
  }

  void _onVenueSelected(int venueId) {
    final v = widget.venues.where((item) => item.id == venueId).firstOrNull;
    if (v != null) {
      setState(() => _selectedVenue = v);
    }
  }

  void _book(Venue v) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => VisualBookingScreen(venue: v)));
  }

  /// "Chỉ đường" ở một dòng của danh sách: bản đồ lấy vị trí của khách rồi vẽ đường tới sân, hiện số km.
  void _routeTo(Venue v) {
    setState(() => _selectedVenue = v);
    routeToMapVenue(v.id);
  }

  Widget _routeButton(Venue v) {
    final label = AppNav.isWide(context);
    return OutlinedButton(
      key: ValueKey('map-route-${v.id}'),
      onPressed: () => _routeTo(v),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryDeep,
        side: const BorderSide(color: AppColors.primary),
        minimumSize: const Size(0, 30),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.symmetric(horizontal: label ? 10 : 8),
        textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 12, fontWeight: FontWeight.w700),
      ),
      child: Tooltip(
        message: 'Chỉ đường đến ${v.name}',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_rounded, size: 16),
            if (label) ...const [SizedBox(width: 4), Text('Chỉ đường')],
          ],
        ),
      ),
    );
  }

  void _locateUserNow() {
    triggerLocateUser();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đang định vị GPS, hãy cho phép quyền vị trí trên trình duyệt.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = AppNav.isWide(context);
    if (wide) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppTopNav(current: AppSection.map, venues: AppNav.fallback(widget.venues)),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 440,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(right: BorderSide(color: AppColors.line)),
              ),
              child: Column(
                children: [
                  _buildControls(wide: true),
                  Expanded(child: _buildVenueList()),
                ],
              ),
            ),
            Expanded(child: _buildMapSection()),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        shape: const Border(bottom: BorderSide(color: AppColors.line)),
        title: const Text('Bản đồ sân', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.ink)),
        actions: [
          IconButton(
            tooltip: 'Định vị vị trí của tôi (GPS)',
            icon: Icon(Icons.my_location_rounded, color: _userLat != null ? AppColors.primary : null),
            onPressed: _locateUserNow,
          ),
          const IconButton(tooltip: 'Mở bản đồ tab riêng', icon: Icon(Icons.open_in_new_rounded), onPressed: openMapInNewTab),
          IconButton(
            tooltip: _isFullScreenMap ? 'Thu nhỏ bản đồ' : 'Bản đồ toàn màn hình',
            icon: Icon(_isFullScreenMap ? Icons.view_agenda_outlined : Icons.fullscreen),
            onPressed: () => setState(() => _isFullScreenMap = !_isFullScreenMap),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            ColoredBox(color: AppColors.surface, child: _buildControls(wide: false)),
            if (_isFullScreenMap)
              Expanded(child: _buildMapSection())
            else ...[
              SizedBox(
                height: (constraints.maxHeight * 0.38).clamp(140.0, 380.0),
                child: _buildMapSection(),
              ),
              Expanded(child: _buildVenueList()),
            ],
          ],
        ),
      ),
    );
  }

  /// Ô tìm kiếm, chip môn thể thao, lọc quận và sắp xếp.
  Widget _buildControls({required bool wide}) {
    final districts = {
      for (final v in widget.venues)
        if (v.district.trim().isNotEmpty) v.district
    }.toList()
      ..sort();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('map-search'),
            controller: _searchController,
            onChanged: (v) => setState(() {
              _query = v;
              _refreshMapVenues();
            }),
            style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.bg,
              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.muted),
              hintText: 'Tìm theo tên sân, quận/huyện, địa chỉ...',
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.line),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _typeFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final (key, label, icon) = _typeFilters[i];
                final selected = _selectedType == key;
                return Material(
                  color: selected ? AppColors.primaryDeep : AppColors.surface,
                  shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.primaryDeep : AppColors.line)),
                  child: InkWell(
                    key: ValueKey('map-type-$key'),
                    customBorder: const StadiumBorder(),
                    onTap: () => setState(() => _selectedType = key),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Icon(icon, size: 15, color: selected ? Colors.white : AppColors.primaryDark),
                          const SizedBox(width: 5),
                          Text(label,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? Colors.white : AppColors.body)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: PopupMenuButton<String>(
                  key: const ValueKey('map-district'),
                  tooltip: 'Lọc theo quận',
                  position: PopupMenuPosition.under,
                  onSelected: (d) => setState(() {
                    _district = d.isEmpty ? null : d;
                    _refreshMapVenues();
                  }),
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: '', child: Text('Tất cả khu vực')),
                    for (final d in districts) PopupMenuItem(value: d, child: Text(d)),
                  ],
                  child: _pill(Icons.tune_rounded, _district ?? 'Bộ lọc', active: _district != null),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PopupMenuButton<String>(
                    key: const ValueKey('map-sort'),
                    tooltip: 'Sắp xếp',
                    position: PopupMenuPosition.under,
                    onSelected: (s) {
                      if (s == 'near' && _userLat == null) _locateUserNow();
                      setState(() => _sort = s);
                    },
                    itemBuilder: (_) => [for (final (k, label) in _sorts) PopupMenuItem(value: k, child: Text(label))],
                    child: _pill(Icons.swap_vert_rounded, _sorts.firstWhere((s) => s.$1 == _sort).$2),
                  ),
                ),
              ),
              if (wide)
                const IconButton(
                  tooltip: 'Mở bản đồ tab riêng',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.muted),
                  onPressed: openMapInNewTab,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String label, {bool active = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: active ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: active ? AppColors.primary : AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primaryDark),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColors.line,
      child: VenueMapViewWidget(
        venues: _mapVenues,
        selectedType: _selectedType,
        initialFocusVenueId: widget.focusVenueId,
        initialRoute: widget.startRoute,
        onVenueSelected: _onVenueSelected,
        onBookVenue: (id) {
          final v = widget.venues.where((item) => item.id == id).firstOrNull;
          if (v != null) _book(v);
        },
        onUserLocated: (lat, lng) {
          setState(() {
            _userLat = lat;
            _userLng = lng;
            _sort = 'near';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã xác định vị trí của bạn. Danh sách xếp từ sân gần nhất.'),
              duration: Duration(seconds: 3),
            ),
          );
        },
        onFilterChanged: (sport) {
          setState(() => _selectedType = sport);
        },
      ),
    );
  }

  Widget _buildVenueList() {
    final venues = _listVenues;
    return Column(
      children: [
        if (_userLat != null)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                const Icon(Icons.my_location_rounded, size: 16, color: AppColors.primaryDeep),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Đã định vị vị trí của bạn',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDeep)),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _userLat = null;
                    _userLng = null;
                    if (_sort == 'near') _sort = 'best';
                  }),
                  child: const Text('Bỏ định vị', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        Expanded(
          child: venues.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.search_off_rounded, size: 40, color: AppColors.faint),
                      SizedBox(height: 10),
                      Text('Không tìm thấy sân phù hợp',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.muted)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  itemCount: venues.length,
                  itemBuilder: (_, i) => _buildRow(venues[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildRow(Venue v) {
    final selected = _selectedVenue?.id == v.id;
    final where = _userLat != null ? _formatDistance(_distanceKm(v)) : v.district;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.primaryMist : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.line, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          key: ValueKey('map-row-${v.id}'),
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () {
            setState(() => _selectedVenue = v);
            focusMapVenue(v.id);
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: VenueImageView(imageUrl: v.displayImage, width: 72, height: 72),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(v.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.star_rounded, size: 14, color: AppColors.cta),
                          const SizedBox(width: 2),
                          Text(v.ratingLabel,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        ],
                      ),
                      Text('${v.hours} · $where',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(v.price,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primaryDeep)),
                          ),
                          const SizedBox(width: 8),
                          if (AppNav.mapSupported) ...[
                            _routeButton(v),
                            const SizedBox(width: 6),
                          ],
                          FilledButton(
                            onPressed: () => _book(v),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.cta,
                              foregroundColor: AppColors.ink,
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              textStyle: const TextStyle(
                                  fontFamily: AppTheme.fontFamily, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            child: const Text('Đặt sân'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
