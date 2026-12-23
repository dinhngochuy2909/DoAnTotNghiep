import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../models/venue.dart';
import '../screens/account_screen.dart';
import '../screens/admin_screen.dart';
import '../screens/booked_screen.dart';
import '../screens/explore_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/featured_screen.dart';
import '../screens/login_screen.dart';
import '../screens/map_screen.dart';
import '../screens/owner_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Các mục của thanh điều hướng trên cùng (bản máy tính).
enum AppSection { home, map, explore, featured, booked, account, none }

/// Dữ liệu và thao tác điều hướng dùng chung giữa các màn hình.
class AppNav {
  AppNav._();

  /// Danh sách sân và sân yêu thích của phiên đang mở; trang chủ cập nhật sau mỗi lần tải.
  static List<Venue> venues = const [];
  static Set<int> favorites = {};

  /// Từ bề rộng này trở lên dùng bố cục máy tính: thanh điều hướng trên, không có thanh dưới.
  static const double wideBreakpoint = 850;

  /// Bề rộng tối đa của nội dung trên màn hình rộng.
  static const double maxContentWidth = 1200;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideBreakpoint;

  /// Danh sách riêng của một màn để truyền cho thanh điều hướng khi phiên chưa tải danh sách chung.
  static List<Venue>? fallback(List<Venue> own) => venues.isEmpty && own.isNotEmpty ? own : null;

  /// Lề ngang để nội dung rộng tối đa [maxWidth] và nằm giữa một vùng rộng [width].
  static double sidePadding(double width, {double maxWidth = maxContentWidth, double min = 24}) {
    final side = (width - maxWidth) / 2;
    return side > min ? side : min;
  }

  /// Bản đồ chỉ chạy trên web (bản Android chưa có), nên nút "Chỉ đường" chỉ hiện khi giá trị này đúng.
  /// Không dùng hằng kIsWeb trực tiếp để kiểm thử bật được nút trên máy chạy thử.
  static bool mapSupported = kIsWeb;

  /// Mở bản đồ và đưa [venue] vào giữa bản đồ, thẻ sân mở sẵn; với [route] thì bản đồ còn lấy vị trí của khách
  /// và vẽ đường tới sân, hiện số km. Khác [go]: mở chồng lên màn hình đang xem để nút quay lại đưa khách về đúng
  /// chỗ đang đặt sân.
  static void showOnMap(BuildContext context, Venue venue, {bool route = false}) {
    // Danh sách chung chưa tải (mở thẳng vào trang đặt sân) thì vẫn có ít nhất sân này
    final all = venues.any((v) => v.id == venue.id) ? venues : [...venues, venue];
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => MapScreen(venues: all, focusVenueId: venue.id, startRoute: route),
    ));
  }

  /// Chuyển sang một mục. Trang chủ là màn hình gốc, các mục khác luôn nằm ngay trên trang chủ
  /// để nút quay lại của trình duyệt không phải lùi qua từng mục đã bấm.
  static void go(BuildContext context, AppSection section, {List<Venue>? venues}) {
    final list = venues ?? AppNav.venues;
    final Widget? screen = switch (section) {
      AppSection.map => MapScreen(venues: list),
      AppSection.explore => ExploreScreen(venues: list),
      AppSection.featured => FeaturedScreen(venues: list, favorites: favorites),
      AppSection.booked => BookedScreen(allVenues: list),
      AppSection.account => AccountScreen(venues: list),
      AppSection.home || AppSection.none => null,
    };
    final navigator = Navigator.of(context);
    if (screen == null) {
      navigator.popUntil((r) => r.isFirst);
    } else {
      navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => screen), (r) => r.isFirst);
    }
  }
}

/// Thanh điều hướng trắng trên cùng: logo, các mục chính, yêu thích, thông báo và tài khoản.
class AppTopNav extends StatelessWidget implements PreferredSizeWidget {
  final AppSection current;

  /// Danh sách sân truyền cho màn hình được mở; null = lấy danh sách chung của phiên.
  final List<Venue>? venues;

  /// Trang chủ tự xử lý (giữ trạng thái yêu thích, cuộn lên đầu); null = dùng cách mặc định.
  final VoidCallback? onHome;
  final VoidCallback? onFavorites;

  const AppTopNav({super.key, this.current = AppSection.none, this.venues, this.onHome, this.onFavorites});

  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  static const _links = [
    (AppSection.home, 'Trang chủ'),
    (AppSection.map, 'Bản đồ'),
    (AppSection.explore, 'Khám phá'),
    (AppSection.featured, 'Nổi bật'),
    (AppSection.booked, 'Lịch đã đặt'),
  ];

  void _openLink(BuildContext context, AppSection section) {
    if (section == AppSection.home && onHome != null) {
      onHome!();
      return;
    }
    if (section == current) return;
    AppNav.go(context, section, venues: venues);
  }

  void _openFavorites(BuildContext context) {
    if (onFavorites != null) {
      onFavorites!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FavoritesScreen(
          allVenues: venues ?? AppNav.venues,
          favoriteIds: AppNav.favorites,
          onToggleFavorite: (id) {
            if (!AppNav.favorites.remove(id)) AppNav.favorites.add(id);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Container(
        height: height,
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final compact = width < 1100;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: AppNav.sidePadding(width)),
              child: Row(
                children: [
                  InkWell(
                    key: const ValueKey('nav-logo'),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () => _openLink(context, AppSection.home),
                    child: const BrandMark(),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (section, label) in _links)
                            _NavLink(
                              key: ValueKey('nav-${section.name}'),
                              label: label,
                              selected: section == current,
                              onTap: () => _openLink(context, section),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ..._roleButtons(context, compact),
                  IconButton(
                    key: const ValueKey('nav-favorites'),
                    tooltip: 'Sân yêu thích',
                    icon: const Icon(Icons.favorite_border_rounded, color: AppColors.body),
                    onPressed: () => _openFavorites(context),
                  ),
                  IconButton(
                    key: const ValueKey('nav-notifications'),
                    tooltip: 'Thông báo',
                    icon: const Icon(Icons.notifications_none_rounded, color: AppColors.body),
                    // hộp thư thông báo nằm ở màn Tài khoản
                    onPressed: () => _openLink(context, AppSection.account),
                  ),
                  const SizedBox(width: 8),
                  _account(context, compact),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Lối vào khu quản lý của chủ sân và quản trị viên.
  List<Widget> _roleButtons(BuildContext context, bool compact) {
    if (!AuthService.isOwner && !AuthService.isAdmin) return const [];
    final admin = AuthService.isAdmin;
    final label = admin ? 'Trang quản trị' : 'Cổng chủ sân';
    final icon = admin ? Icons.admin_panel_settings_outlined : Icons.storefront_outlined;
    void open() => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => admin
                ? AdminScreen(initialVenues: venues ?? AppNav.venues)
                : OwnerScreen(initialVenues: venues ?? AppNav.venues),
          ),
        );
    return [
      if (compact)
        IconButton(
          key: const ValueKey('nav-manage'),
          tooltip: label,
          icon: Icon(icon, color: AppColors.primaryDark),
          onPressed: open,
        )
      else
        TextButton.icon(
          key: const ValueKey('nav-manage'),
          onPressed: open,
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: TextButton.styleFrom(backgroundColor: AppColors.primarySoft, foregroundColor: AppColors.primaryDeep),
        ),
      const SizedBox(width: 4),
    ];
  }

  Widget _account(BuildContext context, bool compact) {
    final user = AuthService.currentUser;
    if (AuthService.isGuest || user == null) {
      return FilledButton(
        key: const ValueKey('nav-login'),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDark,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: const Text('Đăng nhập'),
      );
    }

    final name = user.fullName.trim().isEmpty ? user.email : user.fullName.trim();
    return PopupMenuButton<String>(
      key: const ValueKey('nav-account'),
      tooltip: 'Tài khoản',
      position: PopupMenuPosition.under,
      onSelected: (value) {
        switch (value) {
          case 'account':
            AppNav.go(context, AppSection.account, venues: venues);
          case 'booked':
            AppNav.go(context, AppSection.booked, venues: venues);
          case 'logout':
            confirmLogout(context);
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'account', child: Text('Tài khoản')),
        PopupMenuItem(value: 'booked', child: Text('Lịch đã đặt')),
        PopupMenuDivider(),
        PopupMenuItem(value: 'logout', child: Text('Đăng xuất')),
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InitialsAvatar(name: name, size: 30),
            if (!compact) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
            ],
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  /// Hỏi lại trước khi đăng xuất, xong thì về màn đăng nhập.
  static void confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?', style: TextStyle(color: AppColors.body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              AuthService.logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavLink({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primaryDeep : AppColors.body,
            ),
          ),
        ),
      ),
    );
  }
}

/// Biểu tượng và tên AloBooking.
class BrandMark extends StatelessWidget {
  final bool onDark;

  const BrandMark({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: onDark ? Colors.white : AppColors.primaryDeep,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.sports_tennis, size: 20, color: onDark ? AppColors.primaryDeep : Colors.white),
        ),
        const SizedBox(width: 10),
        Text(
          'AloBooking',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: onDark ? Colors.white : AppColors.ink),
        ),
      ],
    );
  }
}

/// Hình tròn chứa chữ cái đầu của họ và tên.
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;

  const InitialsAvatar({super.key, required this.name, this.size = 32});

  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
    return (words.first.substring(0, 1) + words.last.substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.primaryDeep, shape: BoxShape.circle),
      child: Text(
        initials(name),
        style: TextStyle(color: Colors.white, fontSize: size * 0.38, fontWeight: FontWeight.w700),
      ),
    );
  }
}
