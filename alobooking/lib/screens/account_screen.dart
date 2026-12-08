import 'package:flutter/material.dart';
import '../models/notification_item.dart';
import '../models/venue.dart';
import '../services/auth_service.dart';
import '../services/booking_state.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/booking_status_pill.dart';
import 'booked_screen.dart';
import 'explore_screen.dart';
import 'featured_screen.dart';
import 'login_screen.dart';
import 'map_screen.dart';

class AccountScreen extends StatefulWidget {
  final List<Venue> venues;
  const AccountScreen({super.key, required this.venues});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  static const _districts = [
    'Đống Đa', 'Cầu Giấy', 'Ba Đình', 'Hoàn Kiếm', 'Thanh Xuân', 'Hai Bà Trưng', 'Tây Hồ', 'Nam Từ Liêm'
  ];
  static const _sports = ['Pickleball', 'Cầu lông', 'Bóng đá', 'Tennis', 'Bóng rổ'];
  static const _levels = ['Mới tập chơi', 'Phong trào (Cơ bản)', 'Phong trào (Khá)', 'Bán chuyên', 'Chuyên nghiệp'];

  // Cá nhân hóa thông tin người chơi
  String _district = 'Đống Đa';
  String _sport = 'Pickleball';
  String _level = 'Phong trào (Khá)';

  /// Khu vực đã bấm lưu, ghi dưới tên; chưa lưu thì không đoán thay người dùng.
  String? _savedDistrict;

  List<BookingItem> _upcoming = [];
  List<NotificationItem> _notifications = [];
  bool _loading = false;
  bool _failed = false;

  bool get _signedIn => AuthService.currentUser != null && !AuthService.isGuest;

  @override
  void initState() {
    super.initState();
    if (_signedIn) {
      _loading = true;
      _load();
    }
  }

  /// Lịch sắp tới của chính tài khoản này và thông báo, mỗi thứ chỉ một lần truy vấn theo uid.
  Future<void> _load() async {
    final user = AuthService.currentUser!;
    FirestoreService.lastLoadFailed = false;
    final bookings = FirestoreService.getBookings();
    final notifications = FirestoreService.getNotifications();
    final all = await bookings;
    final failed = FirestoreService.lastLoadFailed;
    final inbox = await notifications;
    if (!mounted) return;
    final upcoming = all.where((b) {
      if (!b.belongsTo(uid: user.uid, phone: user.phone, name: user.fullName)) return false;
      final state = bookingState(b);
      return state == BookingState.upcoming || state == BookingState.pending;
    }).toList()
      ..sort((a, b) => (bookingStart(a) ?? a.createdAt).compareTo(bookingStart(b) ?? b.createdAt));
    setState(() {
      _upcoming = upcoming;
      _notifications = inbox;
      _failed = failed;
      _loading = false;
    });
  }

  void _openBooked() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => BookedScreen(allVenues: widget.venues)));
  }

  void _openLogin() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  void _savePreferences() {
    setState(() => _savedDistrict = _district);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã cập nhật gu thể thao cá nhân hóa thành công!')),
    );
  }

  /// "Hôm nay · 16:15", "Hôm qua · 09:30", còn lại "03/12 · 09:30".
  static String _when(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;
    final day = days == 0 ? 'Hôm nay' : (days == 1 ? 'Hôm qua' : '${two(t.day)}/${two(t.month)}');
    return '$day · ${two(t.hour)}:${two(t.minute)}';
  }

  void _showAllNotifications() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hộp thư thông báo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        content: SizedBox(
          width: 480,
          height: 380,
          child: ListView.separated(
            itemCount: _notifications.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) => _notificationRow(_notifications[i], full: true),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = AppNav.isWide(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: wide
          ? AppTopNav(current: AppSection.account, venues: AppNav.fallback(widget.venues))
          : null,
      bottomNavigationBar: wide ? null : _buildBottomNav(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = AppNav.sidePadding(
              constraints.maxWidth,
              maxWidth: _signedIn ? 960 : 560,
              min: wide ? 24 : 12,
            );
            final content = !_signedIn
                ? [_buildProfile(), const SizedBox(height: 16), _buildGuestCard()]
                : [
                    _buildProfile(),
                    const SizedBox(height: 16),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [_buildBookings(), const SizedBox(height: 16), _buildPreferences()],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 4,
                            child: Column(
                              children: [_buildNotifications(), const SizedBox(height: 16), _buildInfo()],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _buildBookings(),
                      const SizedBox(height: 12),
                      _buildNotifications(),
                      const SizedBox(height: 12),
                      _buildPreferences(),
                      const SizedBox(height: 12),
                      _buildInfo(),
                    ],
                  ];
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(side, wide ? 24 : 12, side, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: content),
            );
          },
        ),
      ),
    );
  }

  Widget _card({required Widget child, String? title, Widget? action}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                ),
                ?action,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }

  Widget _linkButton(String label, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 28),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(label),
      );

  static const _muted = TextStyle(fontSize: 13, height: 1.5, color: AppColors.muted);

  Widget _buildProfile() {
    final user = AuthService.currentUser;
    final name = _signedIn && user!.fullName.trim().isNotEmpty ? user.fullName.trim() : 'Khách vãng lai';
    final role = !_signedIn
        ? 'Khách xem sân (chỉ xem)'
        : AuthService.isAdmin
            ? 'Quản trị viên AloBooking'
            : AuthService.isOwner
                ? 'Chủ sân trên AloBooking'
                : 'Thành viên AloBooking';
    final subtitle = _savedDistrict == null ? role : '$role · $_savedDistrict, Hà Nội';

    final action = _signedIn
        ? FilledButton(
            onPressed: _openBooked,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primarySoft,
              foregroundColor: AppColors.primaryDeep,
            ),
            child: const Text('Xem lịch đã đặt'),
          )
        : FilledButton(
            onPressed: _openLogin,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep),
            child: const Text('Đăng nhập / Đăng ký'),
          );

    final identity = Row(
      children: [
        if (_signedIn)
          InitialsAvatar(name: name, size: 56)
        else
          const CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.primarySoft,
            child: Icon(Icons.person_outline_rounded, color: AppColors.primaryDeep, size: 28),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
              Text(subtitle, style: _muted),
            ],
          ),
        ),
      ],
    );

    return _card(
      child: LayoutBuilder(
        builder: (_, constraints) => constraints.maxWidth < 440
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [identity, const SizedBox(height: 12), action],
              )
            : Row(children: [Expanded(child: identity), const SizedBox(width: 12), action]),
      ),
    );
  }

  Widget _buildGuestCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Bạn chưa đăng nhập. Đăng nhập để đặt sân và xem lịch sử đặt sân.', style: _muted),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openLogin,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Đăng nhập'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookings() {
    return _card(
      title: 'Lịch đã đặt',
      action: _linkButton('Xem tất cả', _openBooked),
      child: _loading
          ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
          : _upcoming.isEmpty
              ? Text(_failed ? 'Chưa tải được lịch đặt sân.' : 'Bạn chưa có lịch sắp tới.', style: _muted)
              : Column(
                  children: [
                    for (final b in _upcoming.take(3))
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b.venueName,
                                      style: const TextStyle(
                                          fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                                  Text('${b.date} · ${b.time} · ${b.field}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            BookingStatusPill(bookingState(b)),
                          ],
                        ),
                      ),
                  ],
                ),
    );
  }

  Widget _buildPreferences() {
    Widget field(String label, String value, List<String> options, ValueChanged<String> onChanged) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.body)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: value,
                isExpanded: true,
                items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o))],
                onChanged: (v) => setState(() => onChanged(v!)),
                style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 13.5, color: AppColors.ink),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ],
          ),
        );

    return _card(
      title: 'Cá nhân hóa trải nghiệm',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field('Khu vực thường chơi', _district, _districts, (v) => _district = v),
          field('Môn thể thao yêu thích', _sport, _sports, (v) => _sport = v),
          field('Trình độ chơi', _level, _levels, (v) => _level = v),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _savePreferences,
              style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep),
              child: const Text('Lưu thông tin'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notificationRow(NotificationItem n, {bool full = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(n.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
          Text(
            n.message,
            maxLines: full ? null : 2,
            overflow: full ? null : TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.body),
          ),
          Text(_when(n.createdAt), style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _buildNotifications() {
    final shown = _notifications.take(3).toList();
    return _card(
      title: 'Thông báo',
      action: _notifications.length > shown.length ? _linkButton('Xem tất cả', _showAllNotifications) : null,
      child: _loading
          ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
          : shown.isEmpty
              ? const Text('Không có thông báo mới.', style: _muted)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _notificationRow(shown[i]),
                    ],
                  ],
                ),
    );
  }

  Widget _buildInfo() {
    final u = AuthService.currentUser!;
    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(value.isEmpty ? 'Chưa cập nhật' : value,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
            ],
          ),
        );
    return _card(
      title: 'Thông tin tài khoản',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line('Họ tên', u.fullName),
          line('Email', u.email),
          line('Điện thoại', u.phone),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: () => AppTopNav.confirmLogout(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.dangerSoft,
              foregroundColor: const Color(0xFFB91C1C),
              minimumSize: const Size(0, 44),
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  /// Thanh dưới của điện thoại, cùng kiểu với trang chủ.
  Widget _buildBottomNav() {
    void replace(Widget screen) =>
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => screen));

    Widget item(IconData icon, String label, VoidCallback onTap, {bool selected = false}) {
      final color = selected ? AppColors.primary : AppColors.muted;
      return InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 2),
              Text(label,
                  style: TextStyle(
                      fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: color)),
            ],
          ),
        ),
      );
    }

    return Material(
      color: AppColors.surface,
      child: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                item(Icons.home_outlined, 'Trang chủ', () => Navigator.pop(context)),
                item(Icons.location_on_outlined, 'Bản đồ', () => replace(MapScreen(venues: widget.venues))),
                item(Icons.article_outlined, 'Khám phá', () => replace(ExploreScreen(venues: widget.venues))),
                item(Icons.local_fire_department_outlined, 'Nổi bật',
                    () => replace(FeaturedScreen(venues: widget.venues))),
                item(Icons.person_rounded, 'Tài khoản', () {}, selected: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
