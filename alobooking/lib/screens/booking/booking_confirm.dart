// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

const _bookingSportNames = {
  'badminton': 'Cầu lông',
  'pickleball': 'Pickleball',
  'football': 'Bóng đá',
  'tennis': 'Tennis',
  'basketball': 'Bóng rổ',
};

extension _BookingConfirm on _VisualBookingScreenState {
  // ─── BẢNG GIÁ ──────────────────────────────────────────────
  void _showPriceInfoDialog() {
    final v = widget.venue;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sân & bảng giá', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            Text(v.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.muted)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildPriceRow('Khung giờ thường (trước 16:00, sau 22:00)',
                    v.hasListedPrice ? _formatCurrency(_priceForHour(10)) : 'Chưa niêm yết'),
                const SizedBox(height: 8),
                _buildPriceRow('Ca giờ vàng (${BookingSlots.goldenLabel})',
                    v.hasListedPrice ? _formatCurrency(_priceForHour(18)) : 'Chưa niêm yết',
                    golden: true),
                const SizedBox(height: 12),
                _buildFactRow(Icons.grid_view_rounded,
                    'Số sân: ${_subCourts.length} sân (${_subCourts.first} … ${_subCourts.last})'),
                _buildFactRow(Icons.schedule_rounded, 'Giờ mở cửa: ${v.hours}'),
                _buildFactRow(Icons.location_on_outlined, v.address),
                if (v.tags.isNotEmpty) _buildFactRow(Icons.check_circle_outline_rounded, 'Tiện ích: ${v.tags.join(', ')}'),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDark),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String price, {bool golden = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: golden ? _Vb.golden : AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: golden ? _Vb.goldenEdge : AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.body))),
          const SizedBox(width: 8),
          Text(price, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primaryDeep)),
        ],
      ),
    );
  }

  Widget _buildFactRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.body))),
        ],
      ),
    );
  }

  // ─── BƯỚC 2: XÁC NHẬN ──────────────────────────────────────
  /// Nhập người đặt, xem lại các khung giờ rồi tạo đơn.
  void _openConfirmPage() {
    final user = AuthService.currentUser;
    final nameCtrl = TextEditingController(text: user?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final noteCtrl = TextEditingController();
    final slots = _selectedList();
    final totalPrice = _totalPrice(slots.map((s) => s.hour));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) {
          void submit() => _submitBooking(
                ctx,
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                slots: slots,
                totalPrice: totalPrice,
              );
          final media = MediaQuery.of(ctx).size;
          final wide = media.width >= AppNav.wideBreakpoint && media.height >= 520;
          final form = _buildBookerCard(nameCtrl, phoneCtrl, noteCtrl);
          final summary = _buildSummaryCard(slots, totalPrice, onConfirm: wide ? submit : null);

          return Scaffold(
            backgroundColor: AppColors.bg,
            body: SafeArea(
              child: Column(
                children: [
                  _buildFlowHeader(ctx, title: 'Xác nhận đặt sân', step: 2),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(wide ? 24 : 12),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 920),
                          child: wide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: form),
                                    const SizedBox(width: 24),
                                    Expanded(child: summary),
                                  ],
                                )
                              : Column(children: [summary, const SizedBox(height: 12), form]),
                        ),
                      ),
                    ),
                  ),
                  if (!wide) _buildConfirmBar(totalPrice, submit),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookerCard(TextEditingController name, TextEditingController phone, TextEditingController note) {
    InputDecoration field(String label, IconData icon) =>
        InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20), isDense: true);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Thông tin người đặt sân', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 4),
          const Text('Chủ sân dùng thông tin này để nhận ra đơn và liên hệ khi cần.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
          const SizedBox(height: 16),
          TextField(controller: name, decoration: field('Họ và tên người đặt *', Icons.person_outline)),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: field('Số điện thoại nhận mã sân *', Icons.phone_outlined),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note,
            minLines: 1,
            maxLines: 3,
            decoration: field('Ghi chú thêm', Icons.note_alt_outlined).copyWith(hintText: 'Ví dụ: thuê thêm vợt, bóng...'),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: const Row(
              children: [
                Icon(Icons.schedule_rounded, size: 18, color: AppColors.primaryDeep),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Chỗ được giữ ${FirestoreService.holdMinutes} phút, quá hạn chưa chuyển khoản thì đơn tự hủy.',
                    style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.primaryDeep),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.line),
            ),
            child: const Row(
              children: [
                Icon(Icons.qr_code_2_rounded, size: 26, color: AppColors.primaryDark),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Chuyển khoản ngân hàng bằng mã VietQR',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      Text('Đơn được xác nhận khi nhận được tiền, không nhận tiền mặt.',
                          style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.check_circle_rounded, size: 20, color: AppColors.primaryDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Tóm tắt sân, ngày, khung giờ và số tiền; trên máy tính kèm luôn nút xác nhận.
  Widget _buildSummaryCard(List<({int court, int hour})> slots, int totalPrice, {VoidCallback? onConfirm}) {
    final v = widget.venue;
    Widget line(String label, String value) => Row(
          children: [
            Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
          ],
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: VenueImageView(imageUrl: v.displayImage, width: 72, height: 72),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_bookingSportNames[v.type] ?? 'Thể thao',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                    Text(v.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    Text(v.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          line('Ngày chơi', _friendlyDate(_selectedDate)),
          const SizedBox(height: 12),
          const Text('Sân & khung giờ đã chọn', style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
          const SizedBox(height: 6),
          for (final s in slots)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(AppRadius.sm)),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${_subCourts[s.court]} · ${_hourText(s.hour)} – ${_hourText(s.hour + 1)}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.body)),
                  ),
                  const SizedBox(width: 8),
                  Text(_formatCurrency(_priceForHour(s.hour)),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ],
              ),
            ),
          const SizedBox(height: 6),
          line('Tổng giờ', '${slots.length}h00'),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Tổng thanh toán', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_formatCurrency(totalPrice),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryDeep)),
              ),
            ],
          ),
          if (onConfirm != null) ...[const SizedBox(height: 14), _buildConfirmButton(onConfirm)],
        ],
      ),
    );
  }

  Widget _buildConfirmButton(VoidCallback onConfirm) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onConfirm,
        style: _ctaStyle(),
        child: const Text('Xác nhận & thanh toán', maxLines: 1, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ),
    );
  }

  /// Thanh đáy của bước xác nhận trên điện thoại.
  Widget _buildConfirmBar(int totalPrice, VoidCallback onConfirm) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Text(_formatCurrency(totalPrice),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primaryDeep)),
          const SizedBox(width: 12),
          Expanded(child: _buildConfirmButton(onConfirm)),
        ],
      ),
    );
  }

  // ─── KHUNG CHUNG CỦA BƯỚC 2 VÀ 3 ───────────────────────────
  /// Thanh đầu trang kèm vạch tiến trình ba bước.
  Widget _buildFlowHeader(BuildContext ctx, {required String title, required int step}) {
    final wide = MediaQuery.of(ctx).size.width >= AppNav.wideBreakpoint;
    final steps = _buildSteps(step);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 4, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
              if (wide) steps,
            ],
          ),
          if (!wide)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(fit: BoxFit.scaleDown, child: steps),
            ),
        ],
      ),
    );
  }

  Widget _buildSteps(int current) {
    const labels = ['Chọn giờ', 'Xác nhận', 'Thanh toán'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.faint),
            ),
          _buildStep(i + 1, labels[i], current),
        ],
      ],
    );
  }

  Widget _buildStep(int number, String label, int current) {
    final done = number < current;
    final active = number == current;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: done ? AppColors.successSoft : (active ? AppColors.primaryDeep : AppColors.bg),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done) ...[
            const Icon(Icons.check_circle_outline_rounded, size: 14, color: AppColors.success),
            const SizedBox(width: 4),
          ],
          Text(
            done ? label : '$number. $label',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: done ? const Color(0xFF166534) : (active ? Colors.white : AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TẠO ĐƠN ───────────────────────────────────────────────
  Future<void> _submitBooking(
    BuildContext pageContext, {
    required String name,
    required String phone,
    required List<({int court, int hour})> slots,
    required int totalPrice,
  }) async {
    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(pageContext).showSnackBar(
        const SnackBar(content: Text('Vui lòng điền đầy đủ họ tên và số điện thoại!')),
      );
      return;
    }

    Navigator.pop(pageContext);
    setState(() => _isLoading = true);

    final courtSummary = slots.map((s) => _subCourts[s.court]).toSet().join(', ');
    final timeSummary = slots.map((s) => '${_hourText(s.hour)} - ${_hourText(s.hour + 1)}').join(', ');

    // Kiểm tra lại ngay trước khi lưu: có ai vừa đặt trùng giờ không
    final latest = await BookingSlots.bookedSlots(widget.venue, _selectedDate, _subCourts.length);
    final clash = _selectedSlots.where(latest.contains).toList();
    if (clash.isNotEmpty) {
      await _loadExistingBookings();
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('Có khung giờ vừa được người khác đặt. Vui lòng chọn lại giờ trống.'),
        ),
      );
      return;
    }

    // Mỗi sân con một đơn để lịch đọc lại chính xác
    final bookingDate = BookingSlots.formatDate(_selectedDate);
    final byCourt = <int, List<int>>{};
    for (final s in slots) {
      byCourt.putIfAbsent(s.court, () => []).add(s.hour);
    }
    // Các đơn của cùng một lần thanh toán dùng chung một mã để khách chuyển khoản một lần
    final baseCode = FirestoreService.newBookingCode();
    final courts = byCourt.entries.toList();
    final bookingIds = [
      for (var i = 1; i <= courts.length; i++) courts.length == 1 ? baseCode : '$baseCode-$i',
    ];
    // Ghi tất cả trong một lần: có giờ nào vừa bị người khác giữ thì không đơn nào được tạo
    final allSaved = await FirestoreService.createBookings(
      courts: [
        for (var i = 0; i < courts.length; i++)
          (
            id: bookingIds[i],
            field: _subCourts[courts[i].key],
            time: BookingSlots.mergeHours(courts[i].value).join(', '),
            amount: _formatCurrency(_totalPrice(courts[i].value)),
          ),
      ],
      customer: name,
      phone: phone,
      venueName: widget.venue.name,
      date: bookingDate,
      paymentMethod: 'Chuyển khoản VietQR',
      ownerId: widget.venue.ownerId,
      venueId: widget.venue.id,
      userId: AuthService.currentUser?.uid ?? '',
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!allSaved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('Không đặt được: có thể khung giờ vừa được người khác giữ, hoặc mất mạng. Hãy chọn lại giờ.'),
        ),
      );
      await _loadExistingBookings();
      return;
    }

    _selectedSlots.clear();
    await _loadExistingBookings();

    if (mounted) {
      _openPaymentPage(
        code: baseCode,
        bookingIds: bookingIds,
        courtSummary: courtSummary,
        timeSummary: timeSummary,
        totalPrice: totalPrice,
      );
    }
  }
}
