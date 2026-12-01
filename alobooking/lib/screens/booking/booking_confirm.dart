// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

extension _BookingConfirm on _VisualBookingScreenState {
  void _showPriceInfoDialog() {
    final v = widget.venue;
    showDialog(
      context: context,
      builder: (ctx) => Theme(
        data: _vbTheme(ctx),
        child: AlertDialog(
        backgroundColor: _Vb.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.sell_outlined, color: _Vb.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Bảng Giá & Chi Tiết Sân\n${widget.venue.name}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPriceRow('Khung giờ thường (trước 16:00, sau 22:00)', v.hasListedPrice ? _formatCurrency(_priceForHour(10)) : 'Chưa niêm yết'),
              const SizedBox(height: 6),
              _buildPriceRow('Ca giờ vàng (${BookingSlots.goldenLabel})', v.hasListedPrice ? _formatCurrency(_priceForHour(18)) : 'Chưa niêm yết'),
              const Divider(height: 20),
              Text('🏟️ Số sân: ${_subCourts.length} sân (${_subCourts.first} … ${_subCourts.last})', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 4),
              Text('⏰ Giờ mở cửa: ${v.hours}', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 4),
              Text('📍 ${v.address}', style: const TextStyle(fontSize: 13)),
              if (v.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('✨ Tiện ích:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                for (final t in v.tags) Text('• $t'),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0369A1)),
            child: const Text('Đã hiểu', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String price) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _Vb.field,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5))),
          Text(price, style: const TextStyle(fontWeight: FontWeight.bold, color: _Vb.accent, fontSize: 13)),
        ],
      ),
    );
  }

  void _showBookingConfirmationSheet() {
    final user = AuthService.currentUser;
    final nameCtrl = TextEditingController(text: user?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final noteCtrl = TextEditingController();
    const paymentMethod = 'Chuyển khoản VietQR';

    final List<Map<String, dynamic>> parsedSlots = [];
    for (final s in _selectedSlots) {
      final parts = s.split('-');
      final courtIdx = int.parse(parts[0]);
      final hour = int.parse(parts[1]);
      parsedSlots.add({
        'courtName': _subCourts[courtIdx],
        'courtIndex': courtIdx,
        'hour': hour,
        'timeStr': '${hour.toString().padLeft(2, '0')}:00 - ${(hour + 1).toString().padLeft(2, '0')}:00',
      });
    }

    parsedSlots.sort((a, b) {
      final cCmp = (a['courtIndex'] as int).compareTo(b['courtIndex'] as int);
      if (cCmp != 0) return cCmp;
      return (a['hour'] as int).compareTo(b['hour'] as int);
    });

    final totalHours = parsedSlots.length;
    final totalPrice = _totalPrice(parsedSlots.map((s) => s['hour'] as int));
    final dateStr = _formatDateKey(_selectedDate);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Theme(
        data: _vbTheme(ctx),
        // BottomSheet đặt Material theo theme SÁNG của ứng dụng nên phải đặt lại màu chữ mặc định cho nền tối
        child: DefaultTextStyle.merge(
        style: const TextStyle(color: _Vb.text),
        child: StatefulBuilder(
        builder: (context, _) => Container(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          decoration: const BoxDecoration(
            color: _Vb.surface2,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF52525B),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Xác Nhận Đặt Sân',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _Vb.text,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C2A45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF075985)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.venue.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _Vb.accent),
                      ),
                      const SizedBox(height: 4),
                      Text('📅 Ngày đặt: $dateStr', style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 6),
                      const Text('🏟️ Các ca giờ đã chọn:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: parsedSlots.map((s) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0369A1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${s['courtName']}: ${s['timeStr']}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          );
                        }).toList(),
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Tổng số giờ: ${totalHours}h00', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(
                            _formatCurrency(totalPrice),
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFFF87171)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Họ và tên người đặt *',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Số điện thoại nhận mã sân *',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú thêm (thuê thêm vợt, bóng...)',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),

                const Text('Thanh toán:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C2A45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF075985)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.qr_code_2, size: 22, color: _Vb.accent),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Chuyển khoản ngân hàng bằng mã VietQR, không nhận tiền mặt. '
                          'Sau khi xác nhận, bạn sẽ nhận mã QR kèm nội dung chuyển khoản; '
                          'đơn được xác nhận khi nhận được tiền. Chỗ được giữ ${FirestoreService.holdMinutes} phút, quá hạn chưa chuyển khoản thì đơn tự hủy.',
                          style: TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFFBAE6FD)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Vui lòng điền đầy đủ họ tên và số điện thoại!')),
                              );
                              return;
                            }

                            Navigator.pop(ctx);
                            setState(() => _isLoading = true);

                            final courtSummary = parsedSlots.map((s) => s['courtName']).toSet().join(', ');
                            final timeSummary = parsedSlots.map((s) => s['timeStr']).join(', ');

                            // Kiểm tra lại ngay trước khi lưu: có ai vừa đặt trùng giờ không
                            final latest = await BookingSlots.bookedSlots(
                                widget.venue, _selectedDate, _subCourts.length);
                            final clash = _selectedSlots.where(latest.contains).toList();
                            if (clash.isNotEmpty) {
                              await _loadExistingBookings();
                              if (!mounted) return;
                              setState(() => _isLoading = false);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: Color(0xFFDC2626),
                                  content: Text('⚠️ Có khung giờ vừa được người khác đặt. Vui lòng chọn lại giờ trống.'),
                                ),
                              );
                              return;
                            }

                            // Mỗi sân con một đơn để lịch đọc lại chính xác
                            final bookingDate = BookingSlots.formatDate(_selectedDate);
                            final byCourt = <int, List<int>>{};
                            for (final s in parsedSlots) {
                              byCourt.putIfAbsent(s['courtIndex'] as int, () => []).add(s['hour'] as int);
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
                              customer: nameCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              venueName: widget.venue.name,
                              date: bookingDate,
                              paymentMethod: paymentMethod,
                              ownerId: widget.venue.ownerId,
                              venueId: widget.venue.id,
                              userId: AuthService.currentUser?.uid ?? '',
                            );

                            if (!mounted) return;
                            setState(() => _isLoading = false);

                            if (!allSaved) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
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
                              _showPaymentDialog(
                                code: baseCode,
                                bookingIds: bookingIds,
                                courtSummary: courtSummary,
                                timeSummary: timeSummary,
                                dateStr: dateStr,
                                totalPrice: totalPrice,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _Vb.gold,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.black)
                        : const Text(
                            'XÁC NHẬN & THANH TOÁN',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
      ),
    );
  }

  Widget _copyRow(BuildContext ctx, String label, String value, {String? copyValue}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 96, child: Text(label, style: const TextStyle(fontSize: 12, color: _Vb.textDim))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
          if (copyValue != null)
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: copyValue));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã sao chép $label'), duration: const Duration(seconds: 1)),
                );
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.copy_rounded, size: 16, color: _Vb.accent),
              ),
            ),
        ],
      ),
    );
  }

  /// Sau khi giữ chỗ: hướng dẫn chuyển khoản (mã QR VietQR dựng sẵn đúng số tiền và nội dung).
  void _showPaymentDialog({
    required String code,
    required List<String> bookingIds,
    required String courtSummary,
    required String timeSummary,
    required String dateStr,
    required int totalPrice,
  }) {
    final content = PaymentConfig.transferContent(code);
    final payload = PaymentConfig.qrPayload(amount: totalPrice, content: content);
    var paid = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Theme(
        data: _vbTheme(ctx),
        child: StatefulBuilder(builder: (ctx, setDialog) {
        if (paid) {
          return AlertDialog(
            backgroundColor: _Vb.surface2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: SizedBox(width: 340, child: PaymentSuccessView(code: code, amount: _formatCurrency(totalPrice))),
          );
        }
        return AlertDialog(
        backgroundColor: _Vb.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Column(
          children: [
            Icon(Icons.account_balance_outlined, color: _Vb.accent, size: 44),
            SizedBox(height: 8),
            Text(
              'CHUYỂN KHOẢN ĐỂ GIỮ SÂN',
              style: TextStyle(fontWeight: FontWeight.w900, color: _Vb.accent, fontSize: 17),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Đơn $code đã được ghi nhận ở trạng thái "Chờ xác nhận". '
                  'Hãy chuyển khoản đúng số tiền và nội dung dưới đây; khi nhận được tiền, đơn được xác nhận.',
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 12),
                if (payload != null)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: QrImageView(data: payload, size: 200, backgroundColor: Colors.white),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2410),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF854D0E)),
                    ),
                    child: Text(
                      'Hệ thống chưa khai báo tài khoản nhận tiền nên chưa tạo được mã QR. '
                      'Vui lòng liên hệ hotline $contactPhone để nhận thông tin chuyển khoản cho đơn $code.',
                      style: const TextStyle(fontSize: 12.5, height: 1.4, color: _Vb.warn),
                    ),
                  ),
                const SizedBox(height: 10),
                if (payload != null) ...[
                  PaymentStatusPanel(
                    bookingIds: bookingIds,
                    fetch: FirestoreService.getBookingStatuses,
                    onPaid: () {
                      setDialog(() => paid = true);
                      // Giữ dấu tích một lát rồi tự chuyển sang lịch đã đặt
                      Future.delayed(const Duration(seconds: 3), () {
                        if (!mounted || !ctx.mounted) return;
                        Navigator.pop(ctx);
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => BookedScreen(allVenues: [widget.venue])),
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  _copyRow(ctx, 'Ngân hàng', PaymentConfig.bankName.isEmpty ? 'BIN ${PaymentConfig.bankBin}' : PaymentConfig.bankName),
                  _copyRow(ctx, 'Số tài khoản', PaymentConfig.accountNo, copyValue: PaymentConfig.accountNo),
                  if (PaymentConfig.accountName.isNotEmpty) _copyRow(ctx, 'Chủ tài khoản', PaymentConfig.accountName),
                ],
                _copyRow(ctx, 'Số tiền', _formatCurrency(totalPrice), copyValue: totalPrice.toString()),
                _copyRow(ctx, 'Nội dung', content, copyValue: content),
                const Divider(height: 20),
                Text('🏟️ ${widget.venue.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                const SizedBox(height: 2),
                Text('📍 $courtSummary', style: const TextStyle(fontSize: 12)),
                Text('⏰ $timeSummary', style: const TextStyle(fontSize: 12)),
                Text('📅 $dateStr', style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => BookedScreen(allVenues: [widget.venue])),
              );
            },
            child: const Text('Xem lịch đã đặt', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _selectedSlots.clear());
              _loadExistingBookings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0369A1)),
            child: const Text('Đóng', style: TextStyle(color: Colors.white)),
          ),
        ],
      );
      }),
      ),
    );
  }
}
