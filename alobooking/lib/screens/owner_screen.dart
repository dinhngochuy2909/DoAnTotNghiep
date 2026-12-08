import 'package:flutter/material.dart';
import '../data/venue_photos.dart';
import '../models/venue.dart';
import '../models/customer.dart';
import '../models/payment.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/admin_stats.dart';
import '../services/booking_slots.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import 'home_screen.dart';
import '../widgets/venue_image_view.dart';
import '../services/platform/image_picker_service.dart';

part 'owner/owner_venues_tab.dart';
part 'owner/owner_venue_dialogs.dart';
part 'owner/owner_business_tabs.dart';

class OwnerScreen extends StatefulWidget {
  final List<Venue> initialVenues;

  /// Mục mở đầu tiên: 0 sân của tôi, 1 doanh thu, 2 đơn đặt, 3 khách quen.
  final int initialTabIndex;

  const OwnerScreen({
    super.key,
    required this.initialVenues,
    this.initialTabIndex = 0,
  });

  @override
  State<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends State<OwnerScreen> with SingleTickerProviderStateMixin {
  /// Thứ tự hiển thị các mục; giá trị là mã mục dùng cho [OwnerScreen.initialTabIndex].
  static const _order = [2, 0, 1, 3];

  late TabController _tabController;
  List<Venue> _allVenues = [];
  List<BookingItem> _allBookings = [];
  List<PaymentItem> _allPayments = [];
  bool _isLoading = false;

  // Lọc
  String _searchVenueQuery = '';
  String _selectedStatusFilter = 'all'; // 'all' | 'approved' | 'pending' | 'rejected'
  String _searchBookingQuery = '';
  String _bookingStatusFilter = 'all'; // 'all' | trạng thái đơn
  String _searchCustomerQuery = '';

  // Chủ sân hiện tại
  String get _currentOwnerId => AuthService.currentUser?.uid ?? '';
  String get _currentOwnerName => AuthService.currentUser?.fullName ?? 'Chủ sân';

  // Chỉ các sân do chính chủ sân này đăng ký (theo ownerId), không suy đoán theo quận hay tên.
  List<Venue> get _myVenues {
    final id = _currentOwnerId;
    if (id.isEmpty) return [];
    return _allVenues.where((v) => v.ownerId == id).toList();
  }

  // Danh sách tên sân của tôi để lọc đơn đặt & doanh thu
  Set<String> get _myVenueNames => _myVenues.map((v) => v.name.trim().toLowerCase()).toSet();

  // Đơn đặt sân chỉ thuộc các sân của chủ sân này (khớp đúng tên sân)
  List<BookingItem> get _myBookings {
    final names = _myVenueNames;
    return _allBookings.where((b) => names.contains(b.venueName.trim().toLowerCase())).toList();
  }

  // Khách đã đặt tại sân của tôi, dựng từ chính các đơn (chủ sân không được đọc hồ sơ người dùng)
  List<CustomerItem> get _myCustomers => FirestoreService.customersFromBookings(_myBookings);

  // Giao dịch thanh toán thuộc đơn đặt của sân tôi
  List<PaymentItem> get _myPayments {
    final myBookingIds = _myBookings.map((b) => b.id).toSet();
    return _allPayments.where((p) => myBookingIds.contains(p.bookingId)).toList();
  }

  final List<String> _districts = [
    'Đống Đa', 'Cầu Giấy', 'Ba Đình', 'Hoàn Kiếm', 'Hai Bà Trưng',
    'Thanh Xuân', 'Tây Hồ', 'Nam Từ Liêm', 'Bắc Từ Liêm', 'Hà Đông',
    'Hoàng Mai', 'Long Biên', 'Gia Lâm', 'Đông Anh', 'Thanh Trì', 'Hoài Đức'
  ];

  // Kho ảnh minh họa theo môn (đã duyệt đúng môn), xem lib/data/venue_photos.dart
  final Map<String, List<String>> _sampleImages = VenuePhotos.bySport;

  @override
  void initState() {
    super.initState();
    final page = (widget.initialTabIndex >= 0 && widget.initialTabIndex < 4) ? widget.initialTabIndex : 0;
    _tabController = TabController(length: 4, vsync: this, initialIndex: _order.indexOf(page));
    _allVenues = List.from(widget.initialVenues);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final fetchedVenues = await FirestoreService.getVenues();
    final fetchedBookings = await FirestoreService.getBookings();
    final fetchedPayments = await FirestoreService.getPayments();
    if (!mounted) return;
    setState(() {
      if (fetchedVenues.isNotEmpty) {
        _allVenues = fetchedVenues;
      }
      _allBookings = fetchedBookings;
      _allPayments = fetchedPayments;
      _isLoading = false;
    });
  }

  void _showToast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: isError ? AppColors.danger : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _backToApp() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  Widget _page(int page) => switch (page) {
        0 => _buildMyVenuesTab(),
        1 => _buildRevenueTab(),
        2 => _buildBookingsTab(),
        _ => _buildCustomersTab(),
      };

  static String _pageLabel(int page) => switch (page) {
        0 => 'Sân của tôi',
        1 => 'Doanh thu & thống kê',
        2 => 'Đơn đặt',
        _ => 'Khách quen',
      };

  static IconData _pageIcon(int page) => switch (page) {
        0 => Icons.stadium_outlined,
        1 => Icons.bar_chart_rounded,
        2 => Icons.receipt_long_outlined,
        _ => Icons.people_alt_outlined,
      };

  /// Số nhắc việc bên cạnh mục: đơn đang chờ, số sân, số khách.
  int _pageCount(int page) => switch (page) {
        0 => _myVenues.length,
        2 => _myBookings.where((b) => AdminStats.isPending(b.status)).length,
        3 => _myCustomers.length,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppNav.wideBreakpoint;
    const loading = Center(child: CircularProgressIndicator(color: AppColors.primary));

    if (wide) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sidebar(),
            Expanded(
              child: _isLoading
                  ? loading
                  : AnimatedBuilder(
                      animation: _tabController,
                      builder: (_, _) => KeyedSubtree(
                        key: ValueKey('owner-page-${_order[_tabController.index]}'),
                        child: _page(_order[_tabController.index]),
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _narrowBar(),
      body: _isLoading
          ? loading
          : TabBarView(controller: _tabController, children: [for (final p in _order) _page(p)]),
    );
  }

  Widget _brandIcon() => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: AppColors.primaryDeep, borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.storefront_outlined, color: Colors.white, size: 20),
      );

  Widget _sidebar() {
    Widget action(String label, IconData icon, VoidCallback onTap, {Color color = AppColors.body, Key? key}) => InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        );

    return Container(
      width: 244,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Row(
                  children: [
                    _brandIcon(),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Cổng chủ sân',
                              style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(_currentOwnerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedBuilder(
                  animation: _tabController,
                  builder: (_, _) => ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [for (var i = 0; i < _order.length; i++) _navItem(i)],
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.line),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    action('Tải lại dữ liệu', Icons.refresh_rounded, _loadData, key: const ValueKey('owner-refresh')),
                    action('Quay lại ứng dụng', Icons.arrow_back_rounded, _backToApp, key: const ValueKey('owner-back')),
                    action('Đăng xuất', Icons.logout_rounded, () => AppTopNav.confirmLogout(context),
                        color: AppColors.danger, key: const ValueKey('owner-logout')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index) {
    final page = _order[index];
    final on = _tabController.index == index;
    final count = _isLoading ? 0 : _pageCount(page);
    final color = on ? AppColors.primaryDeep : AppColors.body;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: on ? AppColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          key: ValueKey('owner-nav-$page'),
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => _tabController.animateTo(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(_pageIcon(page), size: 18, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_pageLabel(page),
                      style: TextStyle(color: color, fontSize: 13, fontWeight: on ? FontWeight.w800 : FontWeight.w600)),
                ),
                if (count > 0)
                  Text('$count', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _narrowBar() {
    return AppBar(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      leading: IconButton(
        key: const ValueKey('owner-back'),
        icon: const Icon(Icons.arrow_back_rounded),
        tooltip: 'Quay lại ứng dụng',
        onPressed: _backToApp,
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cổng chủ sân', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 16)),
          Text(_currentOwnerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
        ],
      ),
      actions: [
        IconButton(
          key: const ValueKey('owner-refresh'),
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Tải lại dữ liệu',
          onPressed: _loadData,
        ),
        IconButton(
          key: const ValueKey('owner-logout'),
          icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
          tooltip: 'Đăng xuất',
          onPressed: () => AppTopNav.confirmLogout(context),
        ),
        const SizedBox(width: 4),
      ],
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: AppColors.primaryDeep,
        indicatorWeight: 3,
        labelColor: AppColors.primaryDeep,
        unselectedLabelColor: AppColors.muted,
        labelStyle: const TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w800, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w600, fontSize: 13),
        tabs: [
          for (final p in _order)
            Tab(
              key: ValueKey('owner-nav-$p'),
              text: _isLoading || _pageCount(p) == 0 ? _pageLabel(p) : '${_pageLabel(p)} (${_pageCount(p)})',
            ),
        ],
      ),
    );
  }
}
