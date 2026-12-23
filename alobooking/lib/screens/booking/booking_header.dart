// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

extension _BookingHeader on _VisualBookingScreenState {
  // ─── 1. THANH ĐẦU TRANG ───────────────────────────────────
  Widget _buildHeader(bool wide) {
    final side = wide ? AppNav.sidePadding(MediaQuery.of(context).size.width) : 4.0;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(wide ? side - 8 : side, 8, side, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Quay lại',
            onPressed: _goBack,
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đặt lịch trực quan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink),
                ),
                Text(
                  '${widget.venue.name} · ${_subCourts.length} sân',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (wide) ...[
            _buildPriceLink(),
            const SizedBox(width: 8),
            if (AppNav.mapSupported) ...[
              TextButton.icon(
                key: const ValueKey('booking-route'),
                onPressed: _openMap,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.primarySoft,
                  foregroundColor: AppColors.primaryDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                icon: const Icon(Icons.directions_rounded, size: 18),
                label: const Text('Chỉ đường'),
              ),
              const SizedBox(width: 8),
            ],
            TextButton.icon(
              onPressed: _openForecast,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primaryDeep,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('AI Dự Báo'),
            ),
          ] else ...[
            if (AppNav.mapSupported)
              IconButton(
                key: const ValueKey('booking-route'),
                tooltip: 'Chỉ đường đến sân',
                onPressed: _openMap,
                icon: const Icon(Icons.directions_rounded, color: AppColors.primaryDark),
              ),
            IconButton(
              tooltip: 'AI Dự Báo',
              onPressed: _openForecast,
              icon: const Icon(Icons.auto_awesome_rounded, color: AppColors.primaryDark),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceLink() {
    return TextButton(
      onPressed: _showPriceInfoDialog,
      style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
      child: const Text('Xem sân & bảng giá', maxLines: 1),
    );
  }

  // ─── 2. CHỌN NGÀY VÀ CHÚ THÍCH MÀU ─────────────────────────
  Widget _buildDateCard({required bool wide}) {
    final month = InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: _pickDate,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.primaryDark),
            const SizedBox(width: 8),
            Text(
              'Tháng ${_selectedDate.month}, ${_selectedDate.year}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: _cardDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              month,
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: wide ? _buildLegend() : FittedBox(fit: BoxFit.scaleDown, child: _buildPriceLink()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (wide) _buildScrollArrow(Icons.chevron_left_rounded, -240),
              Expanded(child: _buildDayStrip()),
              if (wide) _buildScrollArrow(Icons.chevron_right_rounded, 240),
            ],
          ),
          if (!wide) ...[const SizedBox(height: 8), _buildLegend()],
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) _onDateSelected(picked);
  }

  /// 30 ngày tới dạng viên thuốc, vuốt ngang được.
  Widget _buildDayStrip() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        controller: _dateScrollController,
        scrollDirection: Axis.horizontal,
        itemCount: 30,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final date = DateTime.now().add(Duration(days: idx));
          final isSelected = date.year == _selectedDate.year &&
              date.month == _selectedDate.month &&
              date.day == _selectedDate.day;
          final dayOfWeek = idx == 0 ? 'Hôm nay' : const ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'][date.weekday % 7];
          final dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

          return Material(
            color: isSelected ? AppColors.primaryDeep : AppColors.surface,
            shape: StadiumBorder(side: BorderSide(color: isSelected ? AppColors.primaryDeep : AppColors.line)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => _onDateSelected(date),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  child: Text(
                    '$dayOfWeek $dateStr',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : AppColors.body,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildScrollArrow(IconData icon, double delta) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      onPressed: () {
        final position = _dateScrollController.position;
        _dateScrollController.animateTo(
          (position.pixels + delta).clamp(0, position.maxScrollExtent),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      },
      icon: Icon(icon, color: AppColors.muted),
    );
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        _buildLegendItem(_legendBox(AppColors.surface, AppColors.line), 'Trống'),
        _buildLegendItem(
          _legendBox(AppColors.primaryDeep, AppColors.primaryDeep,
              child: const Icon(Icons.check_rounded, size: 11, color: Colors.white)),
          'Đang chọn',
        ),
        _buildLegendItem(
          _legendBox(AppColors.dangerSoft, _Vb.bookedStripe, child: const CustomPaint(painter: _StripePainter())),
          'Đã đặt',
        ),
        _buildLegendItem(_legendBox(_Vb.past, _Vb.past), 'Đã qua'),
      ],
    );
  }

  Widget _legendBox(Color fill, Color edge, {Widget? child}) {
    return Container(
      width: 15,
      height: 15,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(4), border: Border.all(color: edge)),
      child: child,
    );
  }

  Widget _buildLegendItem(Widget box, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        box,
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.body)),
      ],
    );
  }

  // ─── 3. CẢNH BÁO VÀ LƯU Ý ──────────────────────────────────
  /// Cảnh báo theo loại cụm sân (demo, giá tham khảo, chưa niêm yết giá).
  Widget _buildWarnings() {
    final v = widget.venue;
    final warnings = <(String, Key?)>[
      if (v.isDemo)
        (
          'SÂN DEMO: dữ liệu minh họa, không phải cơ sở có thật. Chỉ xem lịch và bảng giá, không đặt hoặc thanh toán được.',
          const ValueKey('demo-venue-notice'),
        ),
      if (v.isImportedListing && v.hasListedPrice)
        ('Giá và giờ mở cửa là mức tham khảo, cơ sở chưa xác nhận trên AloBooking.', null),
      if (!v.hasListedPrice)
        ('Cụm sân chưa niêm yết giá trên AloBooking: chưa đặt online được, vui lòng liên hệ trực tiếp cơ sở.', null),
    ];
    if (warnings.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _Vb.golden,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _Vb.goldenEdge),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (text, key) in warnings)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: _Vb.goldenText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    key: key,
                    style: const TextStyle(fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w600, color: _Vb.goldenText),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// Lưu ý về thanh toán, hủy lịch và đặt lịch cố định.
  Widget _buildNotes() {
    Widget note(IconData icon, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted))),
          ],
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Wrap(
        spacing: 18,
        runSpacing: 4,
        children: [
          note(Icons.qr_code_2_rounded, 'Thanh toán bằng chuyển khoản VietQR, không nhận tiền mặt'),
          note(Icons.block_rounded, 'Lịch đã đặt không hỗ trợ hủy trên ứng dụng'),
          note(Icons.phone_outlined, 'Đặt lịch cố định, liên hệ $contactPhone'),
        ],
      ),
    );
  }
}
