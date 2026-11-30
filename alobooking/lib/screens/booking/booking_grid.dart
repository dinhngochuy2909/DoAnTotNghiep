// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

extension _BookingGrid on _VisualBookingScreenState {
  Widget _buildSynchronizedTimelineMatrix(bool isMobile) {
    final int totalSlots = _endHour - _startHour; // 19 ca giờ: 5:00 -> 24:00
    final double gridWidth = totalSlots * _hourColumnWidth + 30.0;
    final dateKey = _formatDateKey(_selectedDate);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _Vb.surface,
        border: Border.all(color: _Vb.border, width: 1),
      ),
      child: SingleChildScrollView(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cột tên sân: đứng yên khi cuộn ngang theo giờ
            SizedBox(
              width: _VisualBookingScreenState._courtColWidth,
              child: Column(
                children: [
                  Container(
                    height: _VisualBookingScreenState._headerHeight,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: _Vb.header,
                      border: const Border(
                        bottom: BorderSide(color: _Vb.border, width: 1),
                        right: BorderSide(color: _Vb.border, width: 1),
                      ),
                    ),
                    child: Text(
                      '${_subCourts.length} sân',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7DD3FC)),
                    ),
                  ),
                  for (int i = 0; i < _subCourts.length; i++)
                    Container(
                      height: _VisualBookingScreenState._rowHeight,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: _Vb.surface,
                        border: const Border(
                          bottom: BorderSide(color: _Vb.border, width: 1),
                          right: BorderSide(color: _Vb.border, width: 1),
                        ),
                      ),
                      child: Text(
                        _subCourts[i],
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _Vb.accent),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            // Lưới giờ: cuộn ngang
            Expanded(
              child: SingleChildScrollView(
                controller: _timelineScrollController,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: SizedBox(
                  width: gridWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTimeHeaderRow(totalSlots, gridWidth),
                      for (int courtIdx = 0; courtIdx < _subCourts.length; courtIdx++)
                        _buildCourtRow(courtIdx, totalSlots, dateKey, gridWidth),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tiêu đề giờ: mốc 5:00, 6:00, ..., 24:00 nằm đúng trên vạch ngăn giữa các ca giờ.
  Widget _buildTimeHeaderRow(int totalSlots, double gridWidth) {
    return Container(
      width: gridWidth,
      height: _VisualBookingScreenState._headerHeight,
      decoration: const BoxDecoration(
        color: _Vb.header,
        border: Border(bottom: BorderSide(color: _Vb.border, width: 1)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (int idx = 0; idx <= totalSlots; idx++)
            Positioned(
              left: idx == 0 ? 2.0 : idx * _hourColumnWidth - 25.0,
              width: 50.0,
              top: 2,
              bottom: 0,
              child: Column(
                crossAxisAlignment: idx == 0 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${_startHour + idx}:00',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF7DD3FC)),
                      ),
                    ),
                  ),
                  Container(width: 1.5, height: 4.5, color: const Color(0xFFF59E0B)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Hàng ca giờ của một sân con.
  Widget _buildCourtRow(int courtIdx, int totalSlots, String dateKey, double gridWidth) {
    return Container(
      width: gridWidth,
      height: _VisualBookingScreenState._rowHeight,
      decoration: const BoxDecoration(
        color: _Vb.surface,
        border: Border(bottom: BorderSide(color: _Vb.border, width: 1)),
      ),
      child: Row(
        children: [
          for (int hourIdx = 0; hourIdx < totalSlots; hourIdx++)
            _buildSlotCell(courtIdx, hourIdx, totalSlots, dateKey, _VisualBookingScreenState._rowHeight),
          const SizedBox(width: 30.0),
        ],
      ),
    );
  }

  Widget _buildSlotCell(int courtIdx, int hourIdx, int totalSlots, String dateKey, double rowHeight) {
    final int h = _startHour + hourIdx;
    final String slotKey = '$courtIdx-$h';
    final String fullKey = '$dateKey-$courtIdx-$h';

    final bool isSelected = _selectedSlots.contains(slotKey);
    final String? status = _slotStatusMap[fullKey];

    final bool prevSelected = _selectedSlots.contains('$courtIdx-${h - 1}');
    final bool nextSelected = _selectedSlots.contains('$courtIdx-${h + 1}');

    final bool prevBooked = _slotStatusMap['$dateKey-$courtIdx-${h - 1}'] == 'booked';
    final bool nextBooked = _slotStatusMap['$dateKey-$courtIdx-${h + 1}'] == 'booked';

    Color cellColor;
    Border cellBorder;

    if (isSelected) {
      // ĐANG CHỌN: xanh lá đậm, viền xanh lá sáng
      cellColor = _Vb.selected;
      cellBorder = Border(
        top: const BorderSide(color: _Vb.accent, width: 1.5),
        bottom: const BorderSide(color: _Vb.accent, width: 1.5),
        left: prevSelected ? BorderSide.none : const BorderSide(color: _Vb.accent, width: 1.5),
        right: nextSelected ? BorderSide.none : const BorderSide(color: _Vb.accent, width: 1.5),
      );
    } else if (status == 'booked') {
      // ĐÃ ĐẶT: đỏ liền mạch
      cellColor = _Vb.booked;
      const edge = Color(0xFF7F1D1D);
      cellBorder = Border(
        top: const BorderSide(color: edge, width: 0.5),
        bottom: const BorderSide(color: edge, width: 0.5),
        left: prevBooked ? BorderSide.none : const BorderSide(color: edge, width: 1),
        right: nextBooked ? BorderSide.none : const BorderSide(color: edge, width: 1),
      );
    } else if (status == 'locked' || _isPast(h)) {
      cellColor = _Vb.locked;
      cellBorder = Border.all(color: _Vb.border, width: 0.5);
    } else {
      // TRỐNG: ô tối, vạch dọc mảnh trùng với mốc giờ bên trên
      cellColor = _Vb.surface;
      cellBorder = const Border(
        right: BorderSide(color: _Vb.border, width: 1),
      );
    }

    return InkWell(
      key: ValueKey('slot-$courtIdx-$h'),
      mouseCursor: SystemMouseCursors.click,
      onTap: () => _toggleSlot(courtIdx, h),
      child: Container(
        width: _hourColumnWidth,
        height: rowHeight,
        decoration: BoxDecoration(
          color: cellColor,
          border: cellBorder,
        ),
      ),
    );
  }

  // ─── 5. THANH SLIDER ZOOM ──────────────────────────────────
  Widget _buildZoomSliderRow() {
    return Container(
      color: _Vb.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.zoom_out, size: 16, color: _Vb.textDim),
          SizedBox(
            width: 120,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                activeTrackColor: _Vb.accent,
                inactiveTrackColor: _Vb.locked,
                thumbColor: _Vb.accent,
              ),
              child: Slider(
                value: _hourColumnWidth,
                min: 45.0,
                max: 110.0,
                onChanged: (val) {
                  setState(() => _hourColumnWidth = val);
                },
              ),
            ),
          ),
          const Icon(Icons.zoom_in, size: 16, color: _Vb.textDim),
        ],
      ),
    );
  }

  // ─── 6. BOTTOM GREEN BAR (TỔNG GIỜ & NÚT TIẾP THEO) ────────
  Widget _buildEmeraldBottomBar(bool isMobile) {
    final selectedCount = _selectedSlots.length;
    final totalPrice = _totalPrice(_selectedHours());

    return Container(
      decoration: const BoxDecoration(
        color: _Vb.surface,
        border: Border(top: BorderSide(color: _Vb.border, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 20),
          const SizedBox(height: 2),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tổng giờ: ${selectedCount}h00',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Text(
                'Tổng tiền: ${_formatCurrency(totalPrice)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _onNextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: _Vb.gold,
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: const Text(
                'TIẾP THEO',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
