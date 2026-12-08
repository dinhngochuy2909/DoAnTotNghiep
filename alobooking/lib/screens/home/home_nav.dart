// ignore_for_file: invalid_use_of_protected_member
part of '../home_screen.dart';

extension _HomeNav on _HomeScreenState {
  // ==========================================
  // 4. THANH ĐIỀU HƯỚNG DƯỚI (điện thoại)
  // ==========================================
  /// Năm mục ngang hàng. Trang chủ luôn là mục đang chọn vì các mục khác mở màn hình mới.
  /// Chủ sân thấy "Quản lý sân" và "Doanh thu" thay cho "Khám phá" và "Nổi bật".
  Widget _buildBottomNav() {
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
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
                _navItem('home', Icons.home_rounded, 'Trang chủ', _scrollToTop, selected: true),
                _navItem('map', Icons.location_on_outlined, 'Bản đồ', _openMap),
                if (_isOwner) ...[
                  _navItem('manage', Icons.stadium_outlined, 'Quản lý sân',
                      () => open(OwnerScreen(initialVenues: _allVenues, initialTabIndex: 0))),
                  _navItem('revenue', Icons.insights_rounded, 'Doanh thu',
                      () => open(OwnerScreen(initialVenues: _allVenues, initialTabIndex: 1))),
                ] else ...[
                  _navItem('explore', Icons.article_outlined, 'Khám phá',
                      () => open(ExploreScreen(venues: _allVenues))),
                  _navItem('featured', Icons.local_fire_department_outlined, 'Nổi bật',
                      () => open(FeaturedScreen(venues: _allVenues, favorites: _favorites))),
                ],
                _navItem('account', Icons.person_outline_rounded, 'Tài khoản', _openAccount),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Một mục của thanh dưới: biểu tượng trong viên thuốc nền nhạt khi đang chọn, chữ đậm hơn.
  Widget _navItem(String id, IconData icon, String label, VoidCallback onTap, {bool selected = false}) {
    final color = selected ? AppColors.primary : AppColors.muted;
    return InkWell(
      key: ValueKey('bottom-$id'),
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
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: color),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout, color: Color(0xFFEF4444), size: 24),
            SizedBox(width: 10),
            Text(
              'Đăng xuất',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?',
          style: TextStyle(color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Hủy',
              style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              AuthService.logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
