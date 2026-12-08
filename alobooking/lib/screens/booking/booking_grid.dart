// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

extension _BookingGrid on _VisualBookingScreenState {
  // ─── 4. BẢNG GIỜ ───────────────────────────────────────────
  /// Thẻ chứa bảng giờ. Màn hình thấp ([compact]) chỉ giữ bảng để còn chỗ cuộn.
  Widget _buildGridCard({bool compact = false}) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!compact) _buildGridToolbar(),
          Flexible(child: _buildSynchronizedTimelineMatrix()),
          if (!compact) _buildNotes(),
        ],
      ),
    );
  }

  /// Nhãn giờ vàng kèm giá và hai nút phóng to, thu nhỏ bảng.
  Widget _buildGridToolbar() {
    final price = widget.venue.hasListedPrice
        ? ' (${_formatCurrency(_priceForHour(BookingSlots.goldenStartHour))}/h)'
        : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
      child: Row(
        children: [
          // Điện thoại hẹp thì thu chữ lại chứ không cắt mất giá
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _Vb.golden,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: _Vb.goldenEdge),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wb_sunny_outlined, size: 14, color: _Vb.goldenText),
                    const SizedBox(width: 6),
                    Text(
                      'Giờ vàng: ${BookingSlots.goldenLabel}$price',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Vb.goldenText),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildZoomButton(Icons.zoom_out_rounded, 'Thu nhỏ bảng giờ', -13),
          _buildZoomButton(Icons.zoom_in_rounded, 'Phóng to bảng giờ', 13),
        ],
      ),
    );
  }

  Widget _buildZoomButton(IconData icon, String tooltip, double delta) {
    final next = (_hourColumnWidth + delta)
        .clamp(_VisualBookingScreenState._minHourWidth, _VisualBookingScreenState._maxHourWidth);
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      color: AppColors.muted,
      onPressed: next == _hourColumnWidth ? null : () => setState(() => _hourColumnWidth = next),
      icon: Icon(icon),
    );
  }

  Widget _buildSynchronizedTimelineMatrix() {
    final dateKey = _formatDateKey(_selectedDate);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 0, 0, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cột tên sân: đứng yên khi cuộn ngang theo giờ
          SizedBox(
            width: _VisualBookingScreenState._courtColWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCourtLabel('Sân / Giờ', _VisualBookingScreenState._headerHeight, AppColors.muted),
                for (final court in _subCourts)
                  _buildCourtLabel(court, _VisualBookingScreenState._rowHeight, AppColors.ink),
              ],
            ),
          ),
          // Lưới giờ: cuộn ngang
          Expanded(
            child: SingleChildScrollView(
              controller: _timelineScrollController,
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTimeHeaderRow(),
                  for (int courtIdx = 0; courtIdx < _subCourts.length; courtIdx++)
                    Row(
                      children: [
                        for (int h = _startHour; h < _endHour; h++) _buildSlotCell(courtIdx, h, dateKey),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourtLabel(String text, double height, Color color) {
    return SizedBox(
      height: height,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
        ),
      ),
    );
  }

  /// Giờ bắt đầu của từng cột; các cột giờ vàng tô màu hổ phách.
  Widget _buildTimeHeaderRow() {
    return Row(
      children: [
        for (int h = _startHour; h < _endHour; h++)
          SizedBox(
            width: _hourColumnWidth,
            height: _VisualBookingScreenState._headerHeight,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _hourText(h),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: BookingSlots.isGolden(h) ? _Vb.goldenText : AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSlotCell(int courtIdx, int h, String dateKey) {
    final bool isSelected = _selectedSlots.contains('$courtIdx-$h');
    final bool isBooked = _slotStatusMap['$dateKey-$courtIdx-$h'] == 'booked';
    final bool isPast = _isPast(h);

    final (Color fill, Color edge) = isSelected
        ? (AppColors.primaryDeep, AppColors.primaryDeep)
        : isBooked
            ? (AppColors.dangerSoft, _Vb.bookedStripe)
            : isPast
                ? (_Vb.past, _Vb.past)
                : BookingSlots.isGolden(h)
                    ? (_Vb.golden, _Vb.goldenEdge)
                    : (AppColors.surface, AppColors.line);

    Widget cell = Container(
      margin: const EdgeInsets.all(2),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: edge),
      ),
      child: isSelected
          ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
          : isBooked
              ? const CustomPaint(painter: _StripePainter())
              : null,
    );

    // Rê chuột vào ô còn đặt được: tên sân, khung giờ, giá
    if (!isBooked && !isPast) {
      final price = widget.venue.hasListedPrice ? ' · ${_formatCurrency(_priceForHour(h))}' : '';
      cell = Tooltip(
        message: '${_subCourts[courtIdx]} · ${_hourText(h)} – ${_hourText(h + 1)}$price',
        waitDuration: const Duration(milliseconds: 250),
        child: cell,
      );
    }

    return InkWell(
      key: ValueKey('slot-$courtIdx-$h'),
      mouseCursor: SystemMouseCursors.click,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: () => _toggleSlot(courtIdx, h),
      child: SizedBox(width: _hourColumnWidth, height: _VisualBookingScreenState._rowHeight, child: cell),
    );
  }

  // ─── 5. CÁC KHUNG GIỜ ĐÃ CHỌN ──────────────────────────────
  /// Cột bên phải trên máy tính: từng khung đã chọn, tổng giờ, tổng tiền.
  Widget _buildSelectionPanel() {
    final slots = _selectedList();
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Lịch bạn chọn', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.pill)),
                  child: Text(
                    '${slots.length} khung giờ',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primaryDeep),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (slots.isEmpty)
              const Text(
                'Chưa chọn khung giờ nào. Bấm vào ô còn trống trên bảng để chọn.',
                style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: slots.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _buildSelectedSlot(slots[i].court, slots[i].hour),
                ),
              ),
            const Divider(height: 24),
            Text('Tổng giờ: ${slots.length}h00', style: const TextStyle(fontSize: 12.5, color: AppColors.body)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Text('Tổng tiền', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatCurrency(_totalPrice(_selectedHours())),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildNextButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedSlot(int court, int hour) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_subCourts[court], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text(
                  '${_hourText(hour)} – ${_hourText(hour + 1)} · ${_formatCurrency(_priceForHour(hour))}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            key: ValueKey('remove-slot-$court-$hour'),
            tooltip: 'Bỏ khung giờ này',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _selectedSlots.remove('$court-$hour')),
            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  /// Nút sang bước xác nhận; quay vòng khi đang tạo đơn.
  Widget _buildNextButton() {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onNextStep,
        style: _ctaStyle(),
        child: _isLoading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
            : const Text('Tiếp theo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ),
    );
  }

  /// Thanh đáy trên điện thoại: tổng giờ, tổng tiền và nút sang bước tiếp.
  Widget _buildBottomBar() {
    final slots = _selectedList();
    final courts = {for (final s in slots) _subCourts[s.court]};
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng giờ: ${slots.length}h00${courts.length == 1 ? ' · ${courts.first}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
                Text(
                  _formatCurrency(_totalPrice(_selectedHours())),
                  maxLines: 1,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 132, child: _buildNextButton()),
        ],
      ),
    );
  }
}

/// Gạch chéo cho ô đã đặt, để phân biệt được cả khi khó nhìn màu.
class _StripePainter extends CustomPainter {
  const _StripePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _Vb.bookedStripe
      ..strokeWidth = 2;
    for (double x = -size.height; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) => false;
}
