import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../data/contact.dart';
import '../models/venue.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/booking_slots.dart';
import '../services/payment_config.dart';
import '../widgets/payment_status_panel.dart';
import '../widgets/booking_bottom_sheet.dart';
import 'booked_screen.dart';
import 'home_screen.dart';
import 'chatbot_screen.dart';
import '../services/log.dart';

part 'booking/booking_confirm.dart';
part 'booking/booking_header.dart';
part 'booking/booking_grid.dart';

/// Bảng màu nền đen của màn đặt lịch trực quan.
class _Vb {
  static const bg = Color(0xFF0A0A0B); // nền màn hình
  static const surface = Color(0xFF121214); // thanh, khung, ô trống
  static const surface2 = Color(0xFF1A1A1D); // hộp thoại, bảng xác nhận
  static const field = Color(0xFF242428); // dòng/ô nổi trên hộp thoại
  static const header = Color(0xFF17212B); // hàng và cột tiêu đề của bảng giờ
  static const border = Color(0xFF2C2C31);
  static const text = Color(0xFFF4F4F5);
  static const textDim = Color(0xFFA1A1AA);
  static const accent = Color(0xFF38BDF8); // xanh lá sáng
  static const selected = Color(0xFF075985); // ô đang chọn
  static const booked = Color(0xFFB91C1C); // ô đã đặt
  static const locked = Color(0xFF3F3F46); // ô khoá
  static const gold = Color(0xFFFACC15);
  static const warn = Color(0xFFFBBF24);
}

/// Theme tối cho màn hình và các hộp thoại/bảng mở ra từ màn hình này (giữ nguyên phông chữ của ứng dụng).
ThemeData _vbTheme(BuildContext context) {
  final base = Theme.of(context);
  return base.copyWith(
    colorScheme: const ColorScheme.dark(
      primary: _Vb.accent,
      onPrimary: Colors.black,
      secondary: _Vb.accent,
      surface: _Vb.surface2,
      onSurface: _Vb.text,
      error: Color(0xFFF87171),
    ),
    scaffoldBackgroundColor: _Vb.bg,
    canvasColor: _Vb.surface2,
    dividerColor: _Vb.border,
    dividerTheme: const DividerThemeData(color: _Vb.border),
    textTheme: base.textTheme.apply(bodyColor: _Vb.text, displayColor: _Vb.text),
    inputDecorationTheme: const InputDecorationTheme(
      labelStyle: TextStyle(color: _Vb.textDim),
      prefixIconColor: _Vb.textDim,
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: _Vb.border)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: _Vb.accent)),
    ),
  );
}

class VisualBookingScreen extends StatefulWidget {
  final Venue venue;

  /// Ngày mở sẵn khi vào màn hình (mặc định hôm nay), ví dụ khi người dùng chọn một khung giờ ở trang Khám phá.
  final DateTime? initialDate;

  const VisualBookingScreen({
    super.key,
    required this.venue,
    this.initialDate,
  });

  /// Đồng hồ dùng để khóa giờ đã qua; kiểm thử đặt lại để kết quả không phụ thuộc lúc chạy.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<VisualBookingScreen> createState() => _VisualBookingScreenState();
}

class _VisualBookingScreenState extends State<VisualBookingScreen> {
  // Ngày được chọn (mặc định hôm nay)
  late DateTime _selectedDate;
  late final ScrollController _dateScrollController;
  late final ScrollController _timelineScrollController;

  // Độ rộng mỗi ô giờ (mặc định 68px, có thể zoom qua slider)
  double _hourColumnWidth = 52.0;

  // Các sân con của cụm (số sân và tên gọi lấy theo từng cụm sân, không cố định)
  late final List<String> _subCourts;

  // Các ô đang chọn, khoá dạng "chỉ số sân-giờ"
  final Set<String> _selectedSlots = {};

  // Map lưu các slot đã đặt từ trước (server / mẫu)
  final Map<String, String> _slotStatusMap = {};

  bool _isLoading = false;

  // Giờ bắt đầu và kết thúc: từ 5:00 đến 24:00 (chuẩn xác 19 ca giờ theo ảnh mẫu)
  final int _startHour = 5;
  final int _endHour = 24;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final init = widget.initialDate;
    // Không mở vào ngày đã qua
    _selectedDate = (init != null && !DateTime(init.year, init.month, init.day).isBefore(today))
        ? DateTime(init.year, init.month, init.day)
        : today;
    _dateScrollController = ScrollController();
    _timelineScrollController = ScrollController();

    // Khởi tạo danh sách sân con
    _initSubCourts();

    // Nạp dữ liệu các slot mẫu và Firestore
    _loadExistingBookings();
  }

  @override
  void dispose() {
    _dateScrollController.dispose();
    _timelineScrollController.dispose();
    super.dispose();
  }

  void _initSubCourts() {
    _subCourts = widget.venue.courtNames;
  }

  String _formatDateKey(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadExistingBookings() async {
    final date = _selectedDate;
    final dateKey = _formatDateKey(date);
    _slotStatusMap.clear();

    // Đọc các ca đã đặt thật từ Firestore (bỏ đơn đã hủy), nhận cả hai định dạng ngày
    try {
      final booked = await BookingSlots.bookedSlots(widget.venue, date, _subCourts.length);
      // Người dùng đã đổi sang ngày khác trong lúc đang tải -> bỏ kết quả cũ
      if (!mounted || _formatDateKey(_selectedDate) != dateKey) return;
      for (final k in booked) {
        _slotStatusMap['$dateKey-$k'] = 'booked';
      }
      // Bỏ chọn các ô vừa bị người khác đặt
      _selectedSlots.removeWhere((s) => booked.contains(s));
    } catch (e) {
      logError('visual_booking_screen._loadExistingBookings', e);
    }

    if (mounted) setState(() {});
  }

  /// Giá một giờ theo khoảng giá của sân: khung thường = giá thấp, từ 17h = giá cao.
  int _priceForHour(int hour) => BookingSlots.priceForHour(widget.venue, hour);

  int _totalPrice(Iterable<int> hours) => hours.fold(0, (sum, h) => sum + _priceForHour(h));

  /// Các giờ đang chọn (bỏ trùng sân).
  List<int> _selectedHours() =>
      _selectedSlots.map((s) => int.parse(s.split('-')[1])).toList();

  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} đ';
  }

  /// Giờ bắt đầu [hour] của ngày đang xem đã trôi qua thì không đặt được nữa.
  bool _isPast(int hour) =>
      DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, hour).isBefore(VisualBookingScreen.clock());

  void _toggleSlot(int courtIndex, int hour) {
    if (widget.venue.isDemo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đây là sân demo (dữ liệu minh họa, không phải cơ sở có thật) nên không đặt được.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }
    if (!widget.venue.hasListedPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cụm sân này chưa niêm yết giá trên AloBooking nên chưa đặt online được. Vui lòng liên hệ trực tiếp cơ sở.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }
    final dateKey = _formatDateKey(_selectedDate);
    final slotKey = '$courtIndex-$hour';
    final fullKey = '$dateKey-$courtIndex-$hour';

    final status = _slotStatusMap[fullKey];
    if (status == 'booked') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Khung giờ này đã có khách đặt trước! Vui lòng chọn khung giờ trống (màu trắng).'),
          duration: Duration(seconds: 2),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }
    if (_isPast(hour)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Khung giờ này đã qua. Vui lòng chọn giờ muộn hơn.'), duration: Duration(seconds: 2)),
      );
      return;
    }
    if (status == 'locked') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔒 Khung giờ này đang khoá hoặc bảo trì.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    if (status == 'event') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🟪 Khung giờ này đang diễn ra Sự kiện / Giải đấu thi đấu.'),
          duration: Duration(seconds: 2),
          backgroundColor: Color(0xFFD946EF),
        ),
      );
      return;
    }

    setState(() {
      if (_selectedSlots.contains(slotKey)) {
        _selectedSlots.remove(slotKey);
      } else {
        _selectedSlots.add(slotKey);
      }
    });
  }

  void _onDateSelected(DateTime dt) {
    setState(() {
      _selectedDate = dt;
      _selectedSlots.clear();
    });
    _loadExistingBookings();
  }

  void _onNextStep() {
    if (AuthService.isGuest) {
      BookingBottomSheet.showGuestRestrictionDialog(context);
      return;
    }

    if (_selectedSlots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('👉 Vui lòng chạm vào các ô màu trắng trên bảng để chọn sân và khung giờ bạn muốn đặt!'),
          backgroundColor: Color(0xFFD97706),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    _showBookingConfirmationSheet();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;
    final screenWidth = media.width;
    final isMobile = screenWidth < 750;
    // Màn hình thấp (điện thoại xoay ngang): các khối phía trên không đủ chỗ nếu xếp cố định
    final isShort = media.height < 520;

    return Theme(
      data: _vbTheme(context),
      child: Scaffold(
      backgroundColor: _Vb.bg,
      body: SafeArea(
        child: Column(
          children: [
            // ==========================================
            // 1. TOP GREEN APPBAR & HEADER
            // ==========================================
            _buildTopAppBar(isMobile),

            // ==========================================
            // 2. HORIZONTAL DATE PICKER & STATUS LEGEND
            // 3. NOTICE BOX (Lưu ý chuẩn xác theo ảnh mới)
            // ==========================================
            if (isShort)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: media.height * 0.38),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildDateStripAndLegend(isMobile),
                      _buildNoticesBox(isMobile),
                    ],
                  ),
                ),
              )
            else ...[
              _buildDateStripAndLegend(isMobile),
              _buildNoticesBox(isMobile),
            ],

            // ==========================================
            // 4. THE CORE VISUAL TIMELINE MATRIX (5:00 -> 24:00)
            // ==========================================
            Expanded(
              child: _buildSynchronizedTimelineMatrix(isMobile),
            ),

            // ==========================================
            // 5. SLIDER ZOOM TRỰC QUAN (ẩn khi màn hình thấp để dành chỗ cho bảng giờ)
            // ==========================================
            if (!isShort) _buildZoomSliderRow(),

            // ==========================================
            // 6. BOTTOM GREEN BAR VỚI TỔNG GIỜ & TIẾP THEO
            // ==========================================
            _buildEmeraldBottomBar(isMobile),
          ],
        ),
      ),
      ),
    );
  }

  // ─── 4. MA TRẬN GIỜ x SÂN (cột tên sân cố định, cuộn dọc khi cụm có nhiều sân) ──
  static const double _courtColWidth = 96.0;
  static const double _headerHeight = 32.0;
  static const double _rowHeight = 44.0;
}
