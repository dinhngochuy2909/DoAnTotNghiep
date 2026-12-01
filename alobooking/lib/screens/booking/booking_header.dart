// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

extension _BookingHeader on _VisualBookingScreenState {
  // ─── 1. TOP APP BAR ───────────────────────────────────────
  Widget _buildTopAppBar(bool isMobile) {
    return Container(
      color: _Vb.surface,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                );
              }
            },
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            splashRadius: 20,
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Text(
              'ĐẶT LỊCH THEO SÂN - TRỰC QUAN',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          // Nút AI Dự Báo góc phải AppBar
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChatbotScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0369A1), Color(0xFF0284C7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFDE047), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🤖', style: TextStyle(fontSize: 14)),
                    SizedBox(width: 4),
                    Text(
                      'AI Dự Báo',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── 2. DATE STRIP & STATUS LEGEND ─────────────────────────
  Widget _buildDateStripAndLegend(bool isMobile) {
    return Container(
      color: _Vb.surface,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    builder: (ctx, child) => Theme(data: _vbTheme(ctx), child: child!),
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 7)),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (picked != null) _onDateSelected(picked);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        'Tháng ${_selectedDate.month}, ${_selectedDate.year}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),

              Row(
                children: [
                  _buildNavArrow(Icons.chevron_left, () {
                    _dateScrollController.animateTo(
                      (_dateScrollController.offset - 180).clamp(0, _dateScrollController.position.maxScrollExtent),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  }),
                  const SizedBox(width: 6),
                  _buildNavArrow(Icons.chevron_right, () {
                    _dateScrollController.animateTo(
                      (_dateScrollController.offset + 180).clamp(0, _dateScrollController.position.maxScrollExtent),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  }),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          SizedBox(
            height: 48,
            child: ListView.builder(
              controller: _dateScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: 30,
              itemBuilder: (context, idx) {
                final date = DateTime.now().add(Duration(days: idx));
                final isSelected = date.year == _selectedDate.year &&
                    date.month == _selectedDate.month &&
                    date.day == _selectedDate.day;

                String dayOfWeek;
                if (idx == 0) {
                  dayOfWeek = 'Hôm nay';
                } else {
                  const days = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
                  dayOfWeek = days[date.weekday % 7];
                }

                final dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

                return GestureDetector(
                  onTap: () => _onDateSelected(date),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 58,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? _Vb.accent : Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? _Vb.accent : _Vb.border,
                        width: 1,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2))]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayOfWeek,
                          style: TextStyle(
                            color: isSelected ? const Color(0xFF082F49) : _Vb.textDim,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: TextStyle(
                            color: isSelected ? Colors.black : _Vb.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildLegendItem(_Vb.surface, 'Trống', hasBorder: true),
                const SizedBox(width: 14),
                _buildLegendItem(_Vb.booked, 'Đã đặt'),
                const SizedBox(width: 14),
                _buildLegendItem(_Vb.locked, 'Khoá'),
                const SizedBox(width: 14),
                _buildLegendItem(const Color(0xFFD946EF), 'Sự kiện', isEvent: true),
                const SizedBox(width: 18),
                InkWell(
                  onTap: _showPriceInfoDialog,
                  child: const Text(
                    'Xem sân & bảng giá',
                    style: TextStyle(
                      color: Color(0xFFFDE047),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavArrow(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, {bool hasBorder = false, bool isEvent = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: hasBorder ? Border.all(color: const Color(0xFF52525B), width: 1) : null,
          ),
          child: isEvent
              ? const Center(
                  child: Text('!', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                )
              : null,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  // ─── 3. NOTICE BOX (LƯU Ý CHUẨN XÁC THEO ẢNH MẪU) ──────────
  Widget _buildNoticesBox(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: _Vb.surface,
      child: Center(
        child: Column(
          children: [
            Text(
              '${widget.venue.name} · ${_subCourts.length} sân',
              style: const TextStyle(fontSize: 13, color: _Vb.text, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            if (widget.venue.isDemo) ...[
              const SizedBox(height: 3),
              const Text(
                'SÂN DEMO: dữ liệu minh họa, không phải cơ sở có thật. Chỉ xem lịch và bảng giá, không đặt hoặc thanh toán được.',
                key: ValueKey('demo-venue-notice'),
                style: TextStyle(fontSize: 12, color: _Vb.warn, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
            ],
            if (widget.venue.isImportedListing && widget.venue.hasListedPrice) ...[
              const SizedBox(height: 3),
              const Text(
                'Giá và giờ mở cửa là mức tham khảo, cơ sở chưa xác nhận trên AloBooking.',
                style: TextStyle(fontSize: 12, color: _Vb.warn, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
            ],
            if (!widget.venue.hasListedPrice) ...[
              const SizedBox(height: 3),
              const Text(
                'Cụm sân chưa niêm yết giá trên AloBooking: chưa đặt online được, vui lòng liên hệ trực tiếp cơ sở.',
                style: TextStyle(fontSize: 12, color: _Vb.warn, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 3),
            // Text.rich (không phải RichText) để nhận phông chữ của ứng dụng
            Text.rich(
              const TextSpan(
                style: TextStyle(fontSize: 12, color: _Vb.textDim),
                children: [
                  TextSpan(
                    text: 'Lưu ý: ',
                    style: TextStyle(color: Color(0xFFFB923C), fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: 'Nếu bạn cần đặt lịch cố định vui lòng liên hệ: '),
                  TextSpan(
                    text: contactPhone,
                    style: TextStyle(fontWeight: FontWeight.bold, color: _Vb.text),
                  ),
                  TextSpan(text: ' để được hỗ trợ'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            const Text(
              'Thanh toán bằng chuyển khoản VietQR, không nhận tiền mặt',
              style: TextStyle(fontSize: 12, color: _Vb.textDim, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            const Text(
              'Lịch đã đặt không hỗ trợ hủy trên ứng dụng',
              style: TextStyle(fontSize: 12, color: _Vb.textDim, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
