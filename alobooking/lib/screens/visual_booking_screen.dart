import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../data/contact.dart';
import '../models/venue.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/booking_slots.dart';
import '../services/payment_config.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/payment_status_panel.dart';
import '../widgets/booking_bottom_sheet.dart';
import '../widgets/venue_image_view.dart';
import 'booked_screen.dart';
import 'home_screen.dart';
import 'chatbot_screen.dart';
import '../services/log.dart';

part 'booking/booking_confirm.dart';
part 'booking/booking_header.dart';
part 'booking/booking_grid.dart';
part 'booking/booking_payment.dart';

/// Màu riêng của bảng giờ; còn lại dùng [AppColors] như toàn ứng dụng.
class _Vb {
  static const golden = Color(0xFFFFFBEB); // ô trống trong giờ vàng
  static const goldenEdge = Color(0xFFFDE68A);
  static const goldenText = Color(0xFFB45309);
  static const bookedStripe = Color(0xFFFCA5A5);
  static const past = Color(0xFFE9EEF5); // ô giờ đã qua
}

/// Thẻ trắng viền mảnh, dùng chung cho ba bước đặt sân.
BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: AppColors.line),
    );

/// Nút hành động chính của luồng đặt sân: nền vàng, chữ tối.
ButtonStyle _ctaStyle() => ElevatedButton.styleFrom(
      backgroundColor: AppColors.cta,
      foregroundColor: AppColors.ink,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
    );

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

  // Độ rộng mỗi ô giờ (kể cả khe giữa hai ô), phóng to thu nhỏ được
  double _hourColumnWidth = 56.0;
  static const double _minHourWidth = 45.0;
  static const double _maxHourWidth = 110.0;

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

  /// Giá một giờ theo khoảng giá của sân: ngoài ca vàng = giá thấp, ca vàng 16:00 – 22:00 = giá cao.
  int _priceForHour(int hour) => BookingSlots.priceForHour(widget.venue, hour);

  int _totalPrice(Iterable<int> hours) => hours.fold(0, (sum, h) => sum + _priceForHour(h));

  /// Các giờ đang chọn (bỏ trùng sân).
  List<int> _selectedHours() =>
      _selectedSlots.map((s) => int.parse(s.split('-')[1])).toList();

  /// Các ô đang chọn, xếp theo sân rồi theo giờ.
  List<({int court, int hour})> _selectedList() {
    final list = [
      for (final s in _selectedSlots) (court: int.parse(s.split('-')[0]), hour: int.parse(s.split('-')[1])),
    ];
    list.sort((a, b) => a.court != b.court ? a.court - b.court : a.hour - b.hour);
    return list;
  }

  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} đ';
  }

  String _hourText(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  /// "Hôm nay, 07/12/2026", "Thứ 3, 08/12/2026" hoặc "Chủ nhật, 13/12/2026".
  String _friendlyDate(DateTime d) {
    final now = DateTime.now();
    final String day;
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      day = 'Hôm nay';
    } else {
      day = d.weekday == DateTime.sunday ? 'Chủ nhật' : 'Thứ ${d.weekday + 1}';
    }
    return '$day, ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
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
          content: Text('Khung giờ này đã có khách đặt trước. Vui lòng chọn khung giờ còn trống.'),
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
          content: Text('Hãy chọn ít nhất một ô còn trống trên bảng giờ trước khi tiếp tục.'),
          backgroundColor: Color(0xFFB45309),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    _openConfirmPage();
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  void _openForecast() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen()));
  }

  /// Mở bản đồ, phóng tới đúng cụm sân đang đặt và vẽ đường từ vị trí của khách tới đó (nút "Chỉ đường").
  void _openMap() => AppNav.showOnMap(context, widget.venue, route: true);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;
    // Màn hình thấp (điện thoại xoay ngang): các khối phía trên không đủ chỗ nếu xếp cố định
    final isShort = media.height < 520;
    // Đủ rộng và đủ cao thì "Lịch bạn chọn" là cột bên phải, còn lại là thanh tổng tiền ở đáy
    final wide = media.width >= AppNav.wideBreakpoint && !isShort;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(wide),
            Expanded(child: wide ? _buildWideBody() : _buildNarrowBody(isShort)),
            if (!wide) _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  /// Máy tính: thẻ chọn ngày ở trên, bảng giờ bên trái, các khung đã chọn bên phải.
  Widget _buildWideBody() {
    final side = AppNav.sidePadding(MediaQuery.of(context).size.width);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 16, side, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDateCard(wide: true),
          _buildWarnings(),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildGridCard()),
                const SizedBox(width: 16),
                SizedBox(width: 300, child: _buildSelectionPanel()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Điện thoại: chọn ngày rồi tới bảng giờ; tổng tiền nằm ở thanh đáy.
  Widget _buildNarrowBody(bool isShort) {
    final top = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDateCard(wide: false),
        _buildWarnings(),
        // Màn hình thấp: lưu ý cuộn cùng khối trên để nhường chỗ cho bảng giờ
        if (isShort) _buildNotes(),
      ],
    );
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isShort)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.34),
              child: SingleChildScrollView(child: top),
            )
          else
            top,
          const SizedBox(height: 8),
          Expanded(
            child: Align(alignment: Alignment.topCenter, child: _buildGridCard(compact: isShort)),
          ),
        ],
      ),
    );
  }

  // ─── MA TRẬN GIỜ x SÂN (cột tên sân cố định, cuộn dọc khi cụm có nhiều sân) ──
  static const double _courtColWidth = 92.0;
  static const double _headerHeight = 32.0;
  static const double _rowHeight = 44.0;
}
