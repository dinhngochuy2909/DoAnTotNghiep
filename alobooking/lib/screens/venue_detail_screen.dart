import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/contact.dart';
import '../data/venue_photos.dart';
import '../models/venue.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/venue_card.dart';
import '../widgets/venue_image_view.dart';
import '../services/auth_service.dart';
import '../services/booking_slots.dart';
import '../services/firestore_service.dart';
import '../services/venue_hours.dart';
import 'visual_booking_screen.dart';

class VenueDetailScreen extends StatefulWidget {
  final Venue venue;
  final bool isFavorite;
  final Function(int venueId)? onToggleFavorite;

  const VenueDetailScreen({
    super.key,
    required this.venue,
    this.isFavorite = false,
    this.onToggleFavorite,
  });

  @override
  State<VenueDetailScreen> createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends State<VenueDetailScreen> {
  static const _tabs = ['Thông tin', 'Hình ảnh', 'Quy định', 'Đánh giá'];
  static const _sportNames = {
    'pickleball': 'Pickleball',
    'badminton': 'Cầu lông',
    'football': 'Bóng đá',
    'tennis': 'Tennis',
    'basketball': 'Bóng rổ',
  };

  int _tab = 0;
  late bool _isFav;
  final GlobalKey _tabsKey = GlobalKey();

  // Đánh giá thật của khách đã chơi tại sân này
  List<ReviewItem> _reviews = [];
  bool _reviewsLoading = true;
  bool _canReview = false;
  String _playedBookingId = ''; // đơn đã chơi dùng làm mã đánh giá

  @override
  void initState() {
    super.initState();
    _isFav = widget.isFavorite;
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final reviews = await FirestoreService.getReviews(widget.venue.id);
    var can = false;
    final user = AuthService.currentUser;
    if (user != null && !AuthService.isGuest) {
      final bookings = await FirestoreService.getBookings();
      final now = DateTime.now();
      final played = bookings.where((b) {
        if (b.venueName.trim().toLowerCase() != widget.venue.name.trim().toLowerCase()) return false;
        if (!b.belongsTo(uid: user.uid, phone: user.phone, name: user.fullName)) return false;
        if (BookingSlots.isCancelled(b.status) || b.status.toLowerCase().contains('chờ')) return false;
        final d = BookingSlots.parseDate(b.date);
        final r = BookingSlots.parseRanges(b.time);
        if (d == null) return false;
        final endMin = r.isEmpty ? 24 * 60 : r.last.$2;
        return DateTime(d.year, d.month, d.day).add(Duration(minutes: endMin)).isBefore(now);
      }).toList();
      _playedBookingId = played.isEmpty ? '' : played.first.id;
      can = played.isNotEmpty && !reviews.any((r) => r.userId == user.uid);
    }
    if (!mounted) return;
    setState(() {
      _reviews = reviews;
      _canReview = can;
      _reviewsLoading = false;
    });
  }

  Future<void> _writeReview() async {
    var stars = 5;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Đánh giá sân', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setD(() => stars = i),
                      icon: Icon(i <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                          color: const Color(0xFFF59E0B), size: 30),
                    ),
                ],
              ),
              TextField(
                controller: ctrl,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'Chia sẻ trải nghiệm của bạn tại sân này', border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Gửi đánh giá')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final user = AuthService.currentUser!;
    final saved = await FirestoreService.addReview(ReviewItem(
      id: _playedBookingId,
      bookingId: _playedBookingId,
      venueId: widget.venue.id,
      userId: user.uid,
      userName: user.fullName,
      stars: stars,
      comment: ctrl.text.trim(),
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(saved ? 'Cảm ơn bạn đã đánh giá!' : 'Chưa gửi được đánh giá, vui lòng thử lại')),
    );
    if (saved) _loadReviews();
  }

  void _openBookingSheet() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisualBookingScreen(venue: widget.venue),
      ),
    );
  }

  void _showChatDialog() {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.chat_bubble_outline, color: Color(0xFF075985)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Nhắn tin với ${widget.venue.name}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.support_agent, color: Color(0xFF0EA5E9)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Chủ sân thường phản hồi trong vòng 5 phút. Bạn có thể hỏi về tình trạng sân trống hoặc đặt cố định.',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: msgCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Nhập tin nhắn cần hỏi...',
                hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF075985),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã gửi tin nhắn đến quản lý sân!')),
              );
            },
            child: const Text('Gửi tin nhắn'),
          ),
        ],
      ),
    );
  }

  void _share() {
    final v = widget.venue;
    Clipboard.setData(ClipboardData(text: '${v.name}\n${v.address}\nGiờ mở cửa: ${v.hours}\nGiá: ${v.price}'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép thông tin sân để chia sẻ')),
    );
  }

  void _toggleFavorite() {
    setState(() => _isFav = !_isFav);
    widget.onToggleFavorite?.call(widget.venue.id);
  }

  void _showContact() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hotline quản lý sân: $contactPhone')));
  }

  void _showAllPhotos() {
    setState(() => _tab = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _tabsKey.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 300));
      }
    });
  }

  /// Điểm hiển thị: trung bình đánh giá thật; chưa có đánh giá thì điểm của sân; không có gì thì null.
  double? get _shownRating {
    if (_reviews.isNotEmpty) return _reviews.fold<int>(0, (a, r) => a + r.stars) / _reviews.length;
    return widget.venue.rating > 0 ? widget.venue.rating : null;
  }

  String _money(int amount) =>
      '${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} đ';

  String _formatDay(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  BoxDecoration _card() => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      );

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= AppNav.wideBreakpoint ? _buildWide(width) : _buildNarrow();
  }

  // ─── MÁY TÍNH ──────────────────────────────────────────────
  /// Lưới ảnh ở trên; bên dưới là thông tin (trái) và thẻ đặt sân dính theo khi cuộn (phải).
  Widget _buildWide(double width) {
    final side = AppNav.sidePadding(width);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const AppTopNav(),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 8, side, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.maybePop(context),
                      style: TextButton.styleFrom(foregroundColor: AppColors.body),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Quay lại'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildGallery(),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 4, side, 32),
            sliver: SliverCrossAxisGroup(
              slivers: [
                SliverCrossAxisExpanded(
                  flex: 1,
                  sliver: SliverToBoxAdapter(
                    child: Padding(padding: const EdgeInsets.only(top: 12), child: _buildMainColumn(wide: true)),
                  ),
                ),
                SliverConstrainedCrossAxis(
                  maxExtent: 376,
                  sliver: PinnedHeaderSliver(
                    child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 0, 0), child: _buildBookingCard()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Một ảnh lớn và bốn ảnh nhỏ. Sân có ảnh tự đăng chỉ hiện đúng ảnh đó, không ghép ảnh khác bên cạnh.
  Widget _buildGallery() {
    final v = widget.venue;
    final fromSet = v.hasStockImage || VenuePhotos.isBundled(v.displayImage);
    final images = fromSet ? VenuePhotos.gallery(v.type, v.displayImage, v.id, count: 5) : [v.displayImage];
    Widget photo(String url) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: VenueImageView(imageUrl: url, width: double.infinity, height: double.infinity),
        );
    Widget column(List<String> urls) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < urls.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                Expanded(child: photo(urls[i])),
              ],
            ],
          ),
        );
    final small = images.skip(1).toList();
    return SizedBox(
      height: (MediaQuery.sizeOf(context).height * 0.45).clamp(260, 380),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 2, child: photo(images.first)),
              if (small.isNotEmpty) ...[const SizedBox(width: 8), column(small.take(2).toList())],
              if (small.length > 2) ...[const SizedBox(width: 8), column(small.skip(2).take(2).toList())],
            ],
          ),
          if (v.hasStockImage) Positioned(left: 12, bottom: 12, child: _buildStockBadge()),
          if (images.length > 1)
            Positioned(
              right: 12,
              bottom: 12,
              child: FilledButton.icon(
                onPressed: _showAllPhotos,
                style: FilledButton.styleFrom(backgroundColor: AppColors.surface, foregroundColor: AppColors.ink),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Xem tất cả ảnh'),
              ),
            ),
        ],
      ),
    );
  }

  /// Nhãn báo đây là ảnh minh họa theo môn, không phải ảnh thật của sân.
  Widget _buildStockBadge() {
    return Container(
      key: const ValueKey('stock-image-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_camera_outlined, color: Colors.white, size: 13),
          SizedBox(width: 5),
          Text('Ảnh minh họa', style: TextStyle(color: Colors.white, fontSize: 11.5)),
        ],
      ),
    );
  }

  /// Giá từ, bảng giá hai khung, nút đặt lịch, nhắn tin và số liên hệ.
  Widget _buildBookingCard() {
    final v = widget.venue;
    final listed = v.hasListedPrice;
    final unit = v.price.contains('trận') ? '/trận' : '/giờ';
    Widget priceRow(String label, int amount, {bool golden = false}) => Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: golden ? const Color(0xFFFFFBEB) : AppColors.bg,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.body))),
              const SizedBox(width: 8),
              Text('${_money(amount)}$unit',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _card().copyWith(boxShadow: AppShadows.card),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Giá thuê từ', style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
          Text(
            listed
                ? '${_money(Venue.parsePriceRange(v.price)!.$1 * 1000)}$unit'
                : (v.price.trim().isEmpty ? 'Chưa niêm yết' : v.price),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
          ),
          if (listed) ...[
            const SizedBox(height: 4),
            priceRow('Giờ thường', BookingSlots.priceForHour(v, 10)),
            priceRow('Giờ vàng ${BookingSlots.goldenLabel}', BookingSlots.priceForHour(v, 18), golden: true),
          ],
          const SizedBox(height: 16),
          _buildBookButton(),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _showChatDialog,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDeep,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: const Text('Chat với sân'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _showContact,
            style: TextButton.styleFrom(foregroundColor: AppColors.body),
            icon: const Icon(Icons.phone_outlined, size: 16),
            label: const Text('Liên hệ: $contactPhone'),
          ),
        ],
      ),
    );
  }

  Widget _buildBookButton() {
    final guest = AuthService.isGuest;
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        key: const ValueKey('detail-book'),
        onPressed: _openBookingSheet,
        style: ElevatedButton.styleFrom(
          backgroundColor: guest ? AppColors.muted : AppColors.cta,
          foregroundColor: guest ? Colors.white : AppColors.ink,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        ),
        icon: Icon(guest ? Icons.lock_outline : Icons.calendar_month_rounded, size: 18),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(guest ? 'Đặt lịch (chế độ xem)' : 'Đặt lịch ngay',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }

  // ─── ĐIỆN THOẠI ────────────────────────────────────────────
  Widget _buildNarrow() {
    final v = widget.venue;
    Widget round(IconData icon, String tooltip, VoidCallback onTap, {Color color = AppColors.ink}) => IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          style: IconButton.styleFrom(backgroundColor: AppColors.surface),
          icon: Icon(icon, size: 20, color: color),
        );
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VenueImageView(imageUrl: v.displayImage),
                  if (v.hasStockImage) Positioned(right: 12, bottom: 12, child: _buildStockBadge()),
                  Positioned(
                    left: 8,
                    right: 8,
                    top: 8,
                    child: SafeArea(
                      bottom: false,
                      child: Row(
                        children: [
                          round(Icons.arrow_back_rounded, 'Quay lại', () => Navigator.maybePop(context)),
                          const Spacer(),
                          round(Icons.share_outlined, 'Chia sẻ', _share),
                          const SizedBox(width: 4),
                          round(_isFav ? Icons.favorite : Icons.favorite_border, 'Yêu thích', _toggleFavorite,
                              color: _isFav ? AppColors.danger : AppColors.ink),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              child: _buildMainColumn(wide: false),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              // Giá chỉ chiếm vừa đủ, phần còn lại dành cho nút đặt lịch
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Giá thuê từ', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    Text(v.price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: _buildBookButton()),
            ],
          ),
        ),
      ),
    );
  }

  // ─── PHẦN CHUNG ────────────────────────────────────────────
  Widget _buildMainColumn({required bool wide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTitleCard(wide: wide),
        const SizedBox(height: 12),
        _buildTabBar(),
        const SizedBox(height: 12),
        switch (_tab) {
          1 => _buildTabGallery(wide),
          2 => _buildTabRules(),
          3 => _buildTabReviews(wide),
          _ => _buildTabInfo(wide),
        },
      ],
    );
  }

  Widget _tag(String label, Color background, Color color, {IconData? icon, double iconSize = 13}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: iconSize, color: color), const SizedBox(width: 5)],
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  /// Môn, trạng thái mở cửa, nguồn dữ liệu, tên sân và điểm đánh giá.
  Widget _buildTitleCard({required bool wide}) {
    final v = widget.venue;
    final status = VenueHours.statusAt(v.hours, DateTime.now());
    final open = status == OpenStatus.open;
    final (provIcon, provLabel, provColor) = VenueCard.provenance(v);
    final rating = _shownRating;
    final summary = [
      if (rating == null) 'Chưa có đánh giá' else rating.toStringAsFixed(1),
      if (_reviews.isNotEmpty) '${_reviews.length} đánh giá',
      if (!wide) v.address,
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _tag(_sportNames[v.type] ?? v.type, AppColors.primarySoft, AppColors.primaryDeep),
              if (status != OpenStatus.unknown)
                _tag(open ? 'Đang mở' : 'Đã đóng', open ? AppColors.successSoft : AppColors.lineSoft,
                    open ? const Color(0xFF166534) : AppColors.muted,
                    icon: Icons.circle, iconSize: 7),
              _tag(provLabel, AppColors.bg, provColor, icon: provIcon),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            v.name,
            style: TextStyle(fontSize: wide ? 26 : 20, height: 1.25, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.star_rounded, size: 18, color: AppColors.warning),
              const SizedBox(width: 4),
              Expanded(child: Text(summary, style: const TextStyle(fontSize: 13, color: AppColors.muted))),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (AppNav.mapSupported)
                OutlinedButton.icon(
                  key: const ValueKey('detail-route'),
                  onPressed: () => AppNav.showOnMap(context, v, route: true),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryDeep),
                  icon: const Icon(Icons.directions_rounded, size: 18),
                  label: const Text('Chỉ đường'),
                ),
              if (wide) ...[
                OutlinedButton.icon(
                  onPressed: _share,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.body),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Chia sẻ'),
                ),
                OutlinedButton.icon(
                  onPressed: _toggleFavorite,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.body),
                  icon: Icon(_isFav ? Icons.favorite : Icons.favorite_border,
                      size: 18, color: _isFav ? AppColors.danger : AppColors.body),
                  label: Text(_isFav ? 'Đã yêu thích' : 'Yêu thích'),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: _showChatDialog,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryDeep),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Chat với sân'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      key: _tabsKey,
      padding: const EdgeInsets.all(4),
      decoration: _card(),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: Material(
                color: i == _tab ? AppColors.primaryDeep : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  key: ValueKey('detail-tab-$i'),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => setState(() => _tab = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      _tabs[i],
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: i == _tab ? FontWeight.w700 : FontWeight.w500,
                        color: i == _tab ? Colors.white : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  /// Xếp các ô thành hai cột khi đủ rộng, một cột khi hẹp.
  Widget _twoColumns(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 2 : 1;
        final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final c in children) SizedBox(width: width, child: c)],
        );
      },
    );
  }

  Widget _fact(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.md)),
          child: Icon(icon, size: 18, color: AppColors.primaryDeep),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
              Text(value.isEmpty ? 'Chưa cập nhật' : value,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
            ],
          ),
        ),
      ],
    );
  }

  // 1. Tab THÔNG TIN: chỉ hiển thị dữ liệu thật của sân
  Widget _buildTabInfo(bool wide) {
    final v = widget.venue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(
          'Thông tin cụm sân',
          _twoColumns([
            _fact(Icons.sports_tennis, 'Môn', _sportNames[v.type] ?? v.type),
            _fact(Icons.location_on_outlined, 'Địa chỉ', v.address),
            _fact(Icons.map_outlined, 'Khu vực', v.district),
            _fact(Icons.grid_view_rounded, 'Số sân', '${v.courts} sân'),
            _fact(Icons.schedule_rounded, 'Giờ mở cửa', v.hours),
            _fact(Icons.payments_outlined, 'Giá', v.price),
            _fact(Icons.qr_code_2_rounded, 'Thanh toán', 'Chuyển khoản VietQR (không nhận tiền mặt)'),
            if (v.ownerName.trim().isNotEmpty) _fact(Icons.person_outline_rounded, 'Quản lý', v.ownerName),
            // Máy tính đã có số liên hệ ở thẻ đặt sân
            if (!wide) _fact(Icons.phone_outlined, 'Liên hệ', contactPhone),
          ]),
        ),
        if (v.isDemo)
          Container(
            key: const ValueKey('demo-venue-note'),
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: const Text(
              'SÂN DEMO: đây là dữ liệu minh họa do hệ thống tạo để trình diễn, không phải cơ sở có thật. '
              'Địa chỉ chỉ là khu vực gần đúng, giá và giờ mở cửa là mức tham khảo. '
              'Bạn có thể xem lịch và bảng giá nhưng không đặt hoặc thanh toán được.',
              style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF92400E)),
            ),
          ),
        if (v.isImportedListing)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.lineSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Text(
              'Vị trí và thông tin cơ bản lấy từ dữ liệu mở '
              '${v.source == 'overture' ? '© Overture Maps Foundation (giấy phép CDLA-Permissive-2.0)' : '© OpenStreetMap contributors (giấy phép ODbL)'}. '
              'Giá thuê, giờ mở cửa và số sân là mức tham khảo theo mặt bằng chung của môn này, '
              'chưa được cơ sở xác nhận; vui lòng liên hệ trực tiếp để xác nhận trước khi đặt.',
              style: const TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF475569)),
            ),
          ),
        const SizedBox(height: 12),
        _section(
          'Tiện ích',
          v.tags.isEmpty
              ? const Text('Sân chưa cập nhật thông tin tiện ích.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final t in v.tags) _facilityChip(Icons.check_circle_outline_rounded, t)],
                ),
        ),
        const SizedBox(height: 12),
        _buildReviewPreview(wide),
      ],
    );
  }

  /// Điểm trung bình và hai đánh giá mới nhất ngay trong tab Thông tin.
  Widget _buildReviewPreview(bool wide) {
    if (_reviewsLoading) {
      return _section('Đánh giá', const Text('Đang tải đánh giá…', style: TextStyle(fontSize: 12.5, color: AppColors.muted)));
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildScoreRow(wide),
          if (_reviews.isNotEmpty) ...[
            const SizedBox(height: 12),
            _twoColumns([for (final r in _reviews.take(2)) _reviewCard(r)]),
          ],
          if (_reviews.length > 2)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _tab = 3),
                child: Text('Xem tất cả ${_reviews.length} đánh giá'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScoreRow(bool wide) {
    final rating = _shownRating;
    final write = OutlinedButton.icon(
      onPressed: _writeReview,
      style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryDeep),
      icon: const Icon(Icons.rate_review_outlined, size: 18),
      label: const Text('Viết đánh giá'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(rating == null ? '—' : rating.toStringAsFixed(1),
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Icon(i <= (rating?.round() ?? 0) ? Icons.star_rounded : Icons.star_border_rounded,
                            size: 17, color: AppColors.warning),
                    ],
                  ),
                  Text(
                    _reviews.isEmpty
                        ? 'Chưa có đánh giá nào từ khách đã đặt sân.'
                        : '${_reviews.length} đánh giá từ khách đã chơi tại sân này.',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (_canReview && wide) write,
          ],
        ),
        if (_canReview && !wide) Padding(padding: const EdgeInsets.only(top: 8), child: write),
      ],
    );
  }

  Widget _reviewCard(ReviewItem r) {
    final name = r.userName.isEmpty ? 'Khách' : r.userName;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: name, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    Text(_formatDay(r.createdAt), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < r.stars; i++) const Icon(Icons.star_rounded, size: 13, color: AppColors.warning),
                ],
              ),
            ],
          ),
          if (r.comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(r.comment, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.body)),
          ],
        ],
      ),
    );
  }

  // 2. Tab HÌNH ẢNH
  Widget _buildTabGallery(bool wide) {
    // Ảnh chính của sân, rồi các ảnh khác CÙNG MÔN (trước đây luôn hiện ảnh cầu lông cho mọi sân)
    final v = widget.venue;
    final images = VenuePhotos.gallery(v.type, v.displayImage, v.id, count: 8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (v.hasStockImage)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Ảnh minh họa theo môn ${_sportNames[v.type]?.toLowerCase() ?? 'thể thao'}, chưa phải ảnh thực tế của sân.',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: wide ? 3 : 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.3,
          ),
          itemCount: images.length,
          itemBuilder: (ctx, idx) => ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: VenueImageView(imageUrl: images[idx], fit: BoxFit.cover),
          ),
        ),
      ],
    );
  }

  // 3. Tab QUY ĐỊNH
  Widget _buildTabRules() {
    return _section(
      'Hủy lịch và hoàn tiền',
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lịch đã đặt không tự hủy được trên ứng dụng. Nếu có sự cố, hãy liên hệ chủ sân hoặc Hotline/Zalo $contactPhone; '
            'việc hoàn tiền (nếu có) do chủ sân xử lý theo chính sách riêng của từng sân.',
            style: TextStyle(fontSize: 13, color: AppColors.body, height: 1.5),
          ),
          SizedBox(height: 10),
          Text(
            'Quy định chi tiết về trang phục, giờ nhận sân và dịch vụ đi kèm do từng cụm sân quy định. '
            'Vui lòng hỏi trực tiếp chủ sân trước khi đặt.',
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    );
  }

  // 4. Tab ĐÁNH GIÁ: đánh giá thật của khách đã chơi
  Widget _buildTabReviews(bool wide) {
    if (_reviewsLoading) {
      return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildScoreRow(wide),
          if (!_canReview)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Chỉ khách đã chơi xong tại sân này mới có thể viết đánh giá.',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
          for (final r in _reviews) Padding(padding: const EdgeInsets.only(top: 12), child: _reviewCard(r)),
        ],
      ),
    );
  }

  Widget _facilityChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primaryDark),
          const SizedBox(width: 6),
          Flexible(child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.body))),
        ],
      ),
    );
  }
}
