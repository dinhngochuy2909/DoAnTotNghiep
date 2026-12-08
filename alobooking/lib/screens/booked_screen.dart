import 'package:flutter/material.dart';
import '../models/venue.dart';
import '../services/auth_service.dart';
import '../services/booking_state.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/booking_status_pill.dart';
import '../widgets/venue_image_view.dart';
import 'login_screen.dart';
import 'visual_booking_screen.dart';

/// Màn hình SÂN ĐÃ ĐẶT: lịch đặt thật của tài khoản đang đăng nhập (đọc từ Firestore).
class BookedScreen extends StatefulWidget {
  final List<Venue> allVenues;
  const BookedScreen({super.key, this.allVenues = const []});

  @override
  State<BookedScreen> createState() => _BookedScreenState();
}

class _BookedScreenState extends State<BookedScreen> {
  static const _filters = ['Tất cả', 'Sắp diễn ra', 'Đã hoàn tất', 'Đã hủy'];

  int _filter = 0;
  List<BookingItem> _mine = [];
  List<Venue> _venues = [];
  bool _loading = true;
  bool _failed = false;
  String _failureText = '';

  @override
  void initState() {
    super.initState();
    _venues = widget.allVenues;
    _load();
  }

  Future<void> _load() async {
    final user = AuthService.currentUser;
    if (user == null || AuthService.isGuest) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    FirestoreService.lastLoadFailed = false;
    final results = await Future.wait<Object?>([
      FirestoreService.getBookings(),
      if (_venues.isEmpty) FirestoreService.getVenues(),
    ]);
    if (!mounted) return;
    final all = results[0] as List<BookingItem>;
    final failureText = FirestoreService.failureMessage();
    setState(() {
      _failureText = failureText;
      if (results.length > 1) _venues = results[1] as List<Venue>;
      _mine = all.where((b) => b.belongsTo(uid: user.uid, phone: user.phone, name: user.fullName)).toList()
        ..sort((a, b) => (bookingStart(b) ?? b.createdAt).compareTo(bookingStart(a) ?? a.createdAt));
      _failed = FirestoreService.lastLoadFailed;
      _loading = false;
    });
  }

  Venue? _venueOf(BookingItem b) {
    final n = b.venueName.trim().toLowerCase();
    for (final v in _venues) {
      if (v.name.trim().toLowerCase() == n) return v;
    }
    return null;
  }

  List<BookingItem> get _shown {
    bool match(BookingState s) => switch (_filter) {
          1 => s == BookingState.upcoming || s == BookingState.pending,
          2 => s == BookingState.completed,
          3 => s == BookingState.cancelled,
          _ => true,
        };
    return _mine.where((b) => match(bookingState(b))).toList();
  }

  @override
  Widget build(BuildContext context) {
    final wide = AppNav.isWide(context);
    final refresh = IconButton(
      tooltip: 'Tải lại',
      icon: const Icon(Icons.refresh_rounded),
      onPressed: _loading ? null : _load,
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: wide
          ? AppTopNav(current: AppSection.booked, venues: AppNav.fallback(widget.allVenues))
          : AppBar(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.ink,
              title: const Text('Lịch sử đặt sân',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.ink)),
              actions: [refresh],
              shape: const Border(bottom: BorderSide(color: AppColors.line)),
            ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = AppNav.sidePadding(constraints.maxWidth, maxWidth: 900, min: wide ? 24 : 12);
            final items = _loading ? const <BookingItem>[] : _shown;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(side, wide ? 24 : 12, side, 32),
              children: [
                if (wide)
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Lịch sử đặt sân',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      ),
                      _buildFilters(),
                      const SizedBox(width: 8),
                      refresh,
                    ],
                  )
                else
                  _buildFilters(),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (items.isEmpty)
                  _buildEmpty()
                else
                  for (final b in items) _buildBookingCard(b, wide),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < _filters.length; i++)
          Material(
            color: _filter == i ? AppColors.primaryDeep : AppColors.surface,
            shape: StadiumBorder(side: BorderSide(color: _filter == i ? AppColors.primaryDeep : AppColors.line)),
            child: InkWell(
              key: ValueKey('booked-filter-$i'),
              customBorder: const StadiumBorder(),
              onTap: () => setState(() => _filter = i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Text(
                  _filters[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _filter == i ? Colors.white : AppColors.body,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  BoxDecoration get _card => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      );

  Widget _buildEmpty() {
    final loggedOut = AuthService.isGuest;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: _card,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(
              loggedOut ? Icons.lock_outline_rounded : (_failed ? Icons.wifi_off_rounded : Icons.event_busy_rounded),
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            loggedOut
                ? 'Đăng nhập để xem lịch đặt sân'
                : (_failed
                    ? 'Chưa tải được lịch đặt sân'
                    : (_mine.isEmpty ? 'Chưa có lịch đặt sân nào' : 'Không có đơn nào ở mục này')),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          Text(
            loggedOut
                ? 'Lịch đặt sân được lưu theo tài khoản của bạn.'
                : (_failed
                    ? '${_failureText.isEmpty ? 'Kiểm tra kết nối mạng.' : _failureText} Bấm tải lại để thử lại.'
                    : 'Các lịch đặt sân của bạn sẽ xuất hiện tại đây.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.4),
          ),
          if (loggedOut) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep),
              icon: const Icon(Icons.login_rounded, size: 16),
              label: const Text('Đăng nhập'),
            ),
          ] else if (_failed) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Tải lại'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThumbnail(Venue? venue, double size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: venue != null
          ? VenueImageView(imageUrl: venue.displayImage, width: size, height: size)
          : Container(
              width: size,
              height: size,
              color: AppColors.primarySoft,
              child: const Icon(Icons.stadium_outlined, color: AppColors.primaryDark),
            ),
    );
  }

  Widget _buildInfo(String label, String value) {
    return Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.muted),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.body)),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildBookingCard(BookingItem b, bool wide) {
    final venue = _venueOf(b);
    final title = Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(b.venueName, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
        BookingStatusPill(bookingState(b)),
      ],
    );

    final date = _buildInfo('Ngày', b.date);
    final time = _buildInfo('Khung giờ', b.field.isEmpty ? b.time : '${b.time} (${b.field})');
    final address = venue == null || venue.address.isEmpty ? null : _buildInfo('Địa chỉ', venue.address);
    final payment = _buildInfo('Thanh toán', b.paymentMethod);

    final total = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: wide ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        const Text('Tổng tiền', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
        Text(b.amount, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primaryDeep)),
      ],
    );
    final again = venue == null
        ? null
        : FilledButton(
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => VisualBookingScreen(venue: venue))),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.cta,
              foregroundColor: AppColors.ink,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            child: const Text('Đặt lại sân'),
          );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: _card,
      child: wide
          ? Row(
              children: [
                _buildThumbnail(venue, 92),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: date),
                          const SizedBox(width: 12),
                          Expanded(child: time),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: address ?? const SizedBox.shrink()),
                          const SizedBox(width: 12),
                          Expanded(child: payment),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    total,
                    if (again != null) ...[const SizedBox(height: 8), again],
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _buildThumbnail(venue, 56),
                    const SizedBox(width: 12),
                    Expanded(child: title),
                  ],
                ),
                const SizedBox(height: 10),
                date,
                time,
                ?address,
                payment,
                const Divider(height: 20),
                Row(
                  children: [
                    Expanded(child: total),
                    ?again,
                  ],
                ),
              ],
            ),
    );
  }
}
