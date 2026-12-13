// ignore_for_file: invalid_use_of_protected_member
part of '../home_screen.dart';

/// Chip lọc theo môn ở trang chủ: (mã môn, tên, biểu tượng).
const _homeSports = [
  ('all', 'Tất cả sân', Icons.grid_view_rounded),
  ('badminton', 'Cầu lông', Icons.sports_tennis),
  ('pickleball', 'Pickleball', Icons.sports_cricket),
  ('football', 'Bóng đá', Icons.sports_soccer),
  ('tennis', 'Tennis', Icons.sports_baseball),
  ('basketball', 'Bóng rổ', Icons.sports_basketball),
];

/// Phần đầu trang chủ trên máy tính: ảnh lớn, ô tìm sân và hàng chip lọc.
extension _HomeWide on _HomeScreenState {
  Widget _buildHero() {
    return Container(
      height: 300,
      decoration: const BoxDecoration(
        color: AppColors.ink,
        image: DecorationImage(
          image: AssetImage('assets/hero/home.jpg'),
          fit: BoxFit.cover,
          alignment: Alignment(0, -0.35),
          colorFilter: ColorFilter.mode(Color(0x590F172A), BlendMode.srcATop),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Đặt sân thể thao chỉ trong 1 phút',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Chọn sân, chọn giờ, chuyển khoản VietQR',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 15),
          ),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _buildHeroSearch(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSearch() {
    final sport = _homeSports.firstWhere((s) => s.$1 == _selectedType, orElse: () => _homeSports.first);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.floating,
      ),
      child: Row(
        children: [
          Expanded(
            child: PopupMenuButton<String>(
              key: const ValueKey('hero-sport'),
              tooltip: 'Môn thể thao',
              position: PopupMenuPosition.under,
              onSelected: (v) => setState(() {
                _showOnlyMyVenues = false;
                _selectedType = v;
              }),
              itemBuilder: (_) => [
                for (final (key, label, _) in _homeSports)
                  PopupMenuItem(value: key, child: Text(key == 'all' ? 'Tất cả môn' : label)),
              ],
              child: _heroField(Icons.sports_tennis, 'Môn thể thao', _selectedType == 'all' ? 'Tất cả môn' : sport.$2),
            ),
          ),
          const SizedBox(height: 32, child: VerticalDivider()),
          Expanded(
            child: PopupMenuButton<String>(
              key: const ValueKey('hero-district'),
              tooltip: 'Khu vực',
              position: PopupMenuPosition.under,
              constraints: const BoxConstraints(maxHeight: 360, minWidth: 220),
              onSelected: (v) => setState(() => _district = v),
              itemBuilder: (_) => [
                const PopupMenuItem(value: '', child: Text('Toàn Hà Nội')),
                for (final d in _districts) PopupMenuItem(value: d, child: Text(d)),
              ],
              child: _heroField(Icons.location_on_outlined, 'Khu vực', _district.isEmpty ? 'Toàn Hà Nội' : _district),
            ),
          ),
          const SizedBox(height: 32, child: VerticalDivider()),
          Expanded(
            child: InkWell(
              key: const ValueKey('hero-date'),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onTap: _pickPlayDate,
              child: _heroField(Icons.calendar_today_outlined, 'Ngày chơi', _playDateLabel()),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            key: const ValueKey('hero-search'),
            onPressed: _showResults,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: const Text('Tìm sân'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.cta,
              foregroundColor: AppColors.ink,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroField(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ],
            ),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }

  String _playDateLabel() {
    final now = DateTime.now();
    final d = _playDate ?? now;
    final text = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    return DateUtils.isSameDay(d, now) ? 'Hôm nay, $text' : text;
  }

  Future<void> _pickPlayDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _playDate ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: 'Chọn ngày chơi',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked != null && mounted) setState(() => _playDate = picked);
  }

  /// Nút "Tìm sân": các bộ lọc đã áp dụng ngay khi chọn, chỉ cần đưa người dùng xuống danh sách.
  void _showResults() {
    final row = _filterRowKey.currentContext;
    if (row == null) return;
    Scrollable.ensureVisible(row, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
  }

  Widget _buildFilterRow(double sidePadding) {
    final myVenuesCount = _allVenues.where(_isMyVenue).length;
    final chips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (_isOwner) ...[
            _sportChip(
              key: const ValueKey('sport-chip-mine'),
              label: 'Sân của tôi ($myVenuesCount)',
              icon: Icons.stadium_outlined,
              selected: _showOnlyMyVenues,
              onTap: () => setState(() => _showOnlyMyVenues = !_showOnlyMyVenues),
            ),
          ],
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
    );

    final search = SizedBox(
      height: 40,
      child: TextField(
        key: const ValueKey('home-search'),
        focusNode: _searchFocus,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(fontSize: 13, color: AppColors.ink),
        decoration: InputDecoration(
          hintText: 'Tìm theo tên sân, địa chỉ',
          hintStyle: const TextStyle(fontSize: 13, color: AppColors.faint),
          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.muted),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: const BorderSide(color: AppColors.primary),
          ),
        ),
      ),
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _filterButton(const ValueKey('home-nearby'), Icons.near_me_outlined, 'Gần tôi', _openMap),
        const SizedBox(width: 8),
        _filterButton(const ValueKey('home-filter'), Icons.tune_rounded, 'Bộ lọc', _showFilterSheet),
      ],
    );

    return Padding(
      key: _filterRowKey,
      padding: EdgeInsets.fromLTRB(sidePadding, 20, sidePadding, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 1100) {
            return Row(
              children: [
                Expanded(child: chips),
                const SizedBox(width: 12),
                SizedBox(width: 240, child: search),
                const SizedBox(width: 8),
                actions,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              chips,
              const SizedBox(height: 10),
              Row(children: [Expanded(child: search), const SizedBox(width: 8), actions]),
            ],
          );
        },
      ),
    );
  }

  Widget _sportChip({
    required Key key,
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? Colors.white : AppColors.body;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        key: key,
        color: selected ? AppColors.primaryDeep : AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.primaryDeep : AppColors.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: selected ? Colors.white : AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(color: color, fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterButton(Key key, IconData icon, String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      key: key,
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.body,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: const StadiumBorder(),
      ),
    );
  }

  /// Không có sân nào khớp bộ lọc: nói rõ và cho bỏ lọc bằng một nút.
  Widget _buildNoResults() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 40, color: AppColors.faint),
          const SizedBox(height: 12),
          const Text('Không có sân phù hợp', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => setState(() {
              _selectedType = 'all';
              _district = '';
              _showOnlyMyVenues = false;
            }),
            child: const Text('Bỏ bộ lọc môn và khu vực'),
          ),
        ],
      ),
    );
  }

  /// Toàn bộ phần dưới thanh điều hướng trên máy tính: ảnh đầu trang, bộ lọc, lưới sân và chân trang.
  Widget _buildWideBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = AppNav.sidePadding(constraints.maxWidth);
        final content = constraints.maxWidth - side * 2;
        final columns = content < 640 ? 1 : (content < 900 ? 2 : 3);
        const gap = 20.0;
        final cardWidth = (content - gap * (columns - 1)) / columns;
        final cardExtent = cardWidth * (columns == 1 ? 0.56 : 0.58) + 178 + ((_isOwner || _isAdmin) ? 48 : 0);
        final venues = _filteredVenues;

        return CustomScrollView(
          controller: _scrollCtrl,
          slivers: [
            SliverToBoxAdapter(child: _buildHero()),
            SliverToBoxAdapter(child: _buildFilterRow(side)),
            if (_isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (venues.isEmpty && _allVenues.isNotEmpty)
              SliverToBoxAdapter(child: _buildNoResults())
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, 32),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _buildVenueCard(venues[i]),
                    childCount: venues.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: gap,
                    mainAxisExtent: cardExtent,
                  ),
                ),
              ),
            SliverToBoxAdapter(child: AppFooter(actions: _footerActions())),
          ],
        );
      },
    );
  }
}
