import 'package:flutter/material.dart';
import '../data/venue_photos.dart';
import '../models/venue.dart';
import '../models/customer.dart';
import '../models/payment.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/admin_stats.dart';
import '../services/booking_slots.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import '../widgets/venue_image_view.dart';
import '../services/platform/image_picker_service.dart';

part 'owner/owner_venues_tab.dart';
part 'owner/owner_venue_dialogs.dart';
part 'owner/owner_business_tabs.dart';

class OwnerScreen extends StatefulWidget {
  final List<Venue> initialVenues;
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
  late TabController _tabController;
  List<Venue> _allVenues = [];
  List<BookingItem> _allBookings = [];
  List<PaymentItem> _allPayments = [];
  bool _isLoading = false;

  // Lọc
  String _searchVenueQuery = '';
  String _selectedStatusFilter = 'all'; // 'all' | 'approved' | 'pending' | 'rejected'
  String _searchBookingQuery = '';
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
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: (widget.initialTabIndex >= 0 && widget.initialTabIndex < 4)
          ? widget.initialTabIndex
          : 0,
    );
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
        backgroundColor: isError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF0EA5E9),
          secondary: Color(0xFF38BDF8),
          surface: Color(0xFF1E293B),
        ),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A), // Dark slate premium theme
        appBar: _buildOwnerAppBar(),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0EA5E9)))
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildMyVenuesTab(),
                  _buildRevenueTab(),
                  _buildBookingsTab(),
                  _buildCustomersTab(),
                ],
              ),
      ),
    );
  }

  PreferredSizeWidget _buildOwnerAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF1E293B),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
        tooltip: 'Quay lại App',
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          }
        },
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.stadium_outlined, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cổng Quản Trị Chủ Sân',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  letterSpacing: 0.3,
                ),
              ),
              Text(
                'Chủ sân: $_currentOwnerName',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Color(0xFF94A3B8), size: 20),
          tooltip: 'Tải lại',
          onPressed: _loadData,
        ),
        IconButton(
          icon: const Icon(Icons.logout, color: Color(0xFFEF4444), size: 20),
          tooltip: 'Đăng xuất',
          onPressed: () {
            AuthService.logout();
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        ),
        const SizedBox(width: 8),
      ],
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: const Color(0xFF38BDF8),
        indicatorWeight: 3,
        labelColor: const Color(0xFF38BDF8),
        unselectedLabelColor: const Color(0xFF94A3B8),
        labelStyle: const TextStyle(fontFamily: 'Be Vietnam Pro', fontWeight: FontWeight.bold, fontSize: 13.5),
        unselectedLabelStyle: const TextStyle(fontFamily: 'Be Vietnam Pro', fontWeight: FontWeight.w500, fontSize: 13.5),
        tabs: [
          Tab(icon: const Icon(Icons.sports_tennis, size: 18), text: 'Sân Của Tôi (${_myVenues.length})'),
          const Tab(icon: Icon(Icons.analytics_outlined, size: 18), text: 'Doanh Thu & Thống Kê'),
          Tab(icon: const Icon(Icons.calendar_month, size: 18), text: 'Đơn Đặt (${_myBookings.length})'),
          Tab(icon: const Icon(Icons.people_alt_outlined, size: 18), text: 'Khách Quen (${_myCustomers.length})'),
        ],
      ),
    );
  }
}
