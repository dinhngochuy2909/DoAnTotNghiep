// ignore_for_file: invalid_use_of_protected_member
part of '../home_screen.dart';

extension _HomeHeader on _HomeScreenState {
  // ==========================================
  // 1. ĐẦU TRANG TRÊN ĐIỆN THOẠI
  // ==========================================
  /// Nền trắng: logo bên trái; đăng nhập hoặc trang quản trị, yêu thích và thông báo bên phải.
  Widget _buildTopHeader() {
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    const compact = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10)),
      minimumSize: WidgetStatePropertyAll(Size(0, 36)),
    );
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 8, 6, 4),
      child: Row(
        children: [
          // màn hình rất hẹp thì logo co lại thay vì tràn
          const Expanded(
            child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: BrandMark()),
          ),
          if (AuthService.isGuest)
            TextButton(
              key: const ValueKey('home-login'),
              style: compact,
              onPressed: () => open(const LoginScreen()),
              child: const Text('Đăng nhập'),
            )
          else if (_isAdmin)
            TextButton(
              key: const ValueKey('home-admin'),
              style: compact,
              onPressed: () => open(AdminScreen(initialVenues: _allVenues)),
              child: const Text('Quản trị'),
            ),
          IconButton(
            key: const ValueKey('home-favorites'),
            tooltip: 'Sân yêu thích',
            icon: const Icon(Icons.favorite_border_rounded, color: AppColors.body),
            onPressed: _openFavorites,
          ),
          IconButton(
            key: const ValueKey('home-notifications'),
            tooltip: 'Thông báo',
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.body),
            // hộp thư thông báo nằm ở màn Tài khoản
            onPressed: () => open(AccountScreen(venues: _allVenues)),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. Ô TÌM SÂN TRÊN ĐIỆN THOẠI
  // ==========================================
  Widget _buildSearchBar() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color),
        );
    final filtering = _selectedType != 'all';
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: TextField(
        key: const ValueKey('home-search'),
        focusNode: _searchFocus,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
        decoration: InputDecoration(
          hintText: 'Tìm sân cầu lông, pickleball, khu vực...',
          hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.faint),
          prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.muted),
          suffixIcon: IconButton(
            key: const ValueKey('home-filter'),
            tooltip: 'Bộ lọc',
            onPressed: _showFilterSheet,
            icon: Badge(
              isLabelVisible: filtering,
              smallSize: 7,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.tune_rounded, size: 20, color: filtering ? AppColors.primaryDeep : AppColors.muted),
            ),
          ),
          filled: true,
          fillColor: AppColors.bg,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: border(AppColors.line),
          focusedBorder: border(AppColors.primary),
        ),
      ),
    );
  }

  // ==========================================
  // 2.4 LỐI VÀO QUẢN LÝ SÂN (CHỦ SÂN)
  // ==========================================
  Widget _buildOwnerQuickManagementBanner() {
    final myVenuesCount = _allVenues.where(_isMyVenue).length;
    void openPortal(int tab) => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OwnerScreen(initialVenues: _allVenues, initialTabIndex: tab)),
        );
    const compact = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
      minimumSize: WidgetStatePropertyAll(Size(0, 38)),
    );

    return Container(
      key: const ValueKey('home-owner-banner'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryMist,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primarySoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Sân của bạn: $myVenuesCount',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 2),
          const Text(
            'Sửa thông tin sân, xem đơn đặt và doanh thu.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('home-owner-manage'),
                style: compact,
                onPressed: () => openPortal(0),
                icon: const Icon(Icons.stadium_outlined, size: 17),
                label: const Text('Quản lý sân'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('home-owner-revenue'),
                style: compact,
                onPressed: () => openPortal(1),
                icon: const Icon(Icons.insights_rounded, size: 17),
                label: const Text('Doanh thu'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2.5 HÀNG CHIP LỌC TRÊN ĐIỆN THOẠI
  // ==========================================
  Widget _buildCategoryChipsRow() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            if (_isOwner)
              _sportChip(
                key: const ValueKey('sport-chip-mine'),
                label: 'Sân của tôi (${_allVenues.where(_isMyVenue).length})',
                icon: Icons.stadium_outlined,
                selected: _showOnlyMyVenues,
                onTap: () => setState(() => _showOnlyMyVenues = !_showOnlyMyVenues),
              ),
            for (final (key, label, icon) in _homeSports)
              _sportChip(
                key: ValueKey('sport-chip-$key'),
                label: label,
                icon: icon,
                selected: !_showOnlyMyVenues && _selectedType == key,
                onTap: () => setState(() {
                  _showOnlyMyVenues = false;
                  _selectedType = key;
                }),
              ),
          ],
        ),
      ),
    );
  }

  // ── FILTER BOTTOM SHEET ──
  void _showFilterSheet() {
    String tempType = _selectedType;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheetState) => Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Lọc theo loại sân',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _homeSports.map((t) {
                  final (key, label, icon) = t;
                  final selected = tempType == key;
                  return GestureDetector(
                    onTap: () =>
                        setSheetState(() => tempType = key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF0284C7)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF0284C7)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 18, color: selected ? Colors.white : const Color(0xFF0284C7)),
                          const SizedBox(width: 8),
                          Text(
                            label,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF475569),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() => _selectedType = 'all');
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Xóa bộ lọc',
                          style: TextStyle(color: Color(0xFF64748B))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() => _selectedType = tempType);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Áp dụng',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  String _getSportEmoji(String type) {
    switch (type) {
      case 'football':
        return '⚽';
      case 'tennis':
        return '🎾';
      case 'pickleball':
        return '🏓';
      case 'basketball':
        return '🏀';
      default:
        return '🏸';
    }
  }
}
