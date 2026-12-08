// ignore_for_file: invalid_use_of_protected_member
part of '../visual_booking_screen.dart';

extension _BookingPayment on _VisualBookingScreenState {
  // ─── BƯỚC 3: CHUYỂN KHOẢN ──────────────────────────────────
  /// Sau khi giữ chỗ: mã QR VietQR dựng sẵn đúng số tiền và nội dung, rồi chờ tiền về.
  void _openPaymentPage({
    required String code,
    required List<String> bookingIds,
    required String courtSummary,
    required String timeSummary,
    required int totalPrice,
  }) {
    final content = PaymentConfig.transferContent(code);
    final payload = PaymentConfig.qrPayload(amount: totalPrice, content: content);
    final deadline = DateTime.now().add(const Duration(minutes: FirestoreService.holdMinutes));
    final dateLabel = _friendlyDate(_selectedDate);
    var paid = false;
    var movedToBooked = false;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (ctx, setPage) {
            void showBooked() {
              if (movedToBooked || !mounted || !ctx.mounted) return;
              movedToBooked = true;
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => BookedScreen(allVenues: [widget.venue])),
              );
            }

            final wide = MediaQuery.of(ctx).size.width >= 760;

            final qrSide = Container(
              color: AppColors.primaryMist,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HoldCountdown(deadline: deadline),
                  const SizedBox(height: 16),
                  if (payload != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.line),
                      ),
                      // Khung cố định để thẻ hai cột tính được chiều cao
                      child: SizedBox(
                        width: 216,
                        height: 216,
                        child: QrImageView(data: payload, size: 216, backgroundColor: Colors.white),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _Vb.golden,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: _Vb.goldenEdge),
                      ),
                      child: Text(
                        'Hệ thống chưa khai báo tài khoản nhận tiền nên chưa tạo được mã QR. '
                        'Vui lòng liên hệ hotline $contactPhone để nhận thông tin chuyển khoản cho đơn $code.',
                        style: const TextStyle(fontSize: 12.5, height: 1.4, color: _Vb.goldenText),
                      ),
                    ),
                  const SizedBox(height: 16),
                  const Text('Mã đơn đặt sân', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  Text(code, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.venue.name}\n$courtSummary · $timeSummary\n$dateLabel',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted),
                  ),
                ],
              ),
            );

            final infoSide = Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Thông tin chuyển khoản VietQR',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 6),
                  Text(
                    'Đơn $code đang chờ xác nhận. Chuyển đúng số tiền và nội dung dưới đây; '
                    'khi nhận được tiền, đơn được xác nhận.',
                    style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  if (payload != null) ...[
                    _copyRow(ctx, 'Ngân hàng',
                        PaymentConfig.bankName.isEmpty ? 'BIN ${PaymentConfig.bankBin}' : PaymentConfig.bankName),
                    _copyRow(ctx, 'Số tài khoản', PaymentConfig.accountNo),
                    if (PaymentConfig.accountName.isNotEmpty) _copyRow(ctx, 'Chủ tài khoản', PaymentConfig.accountName),
                  ],
                  _copyRow(ctx, 'Số tiền', _formatCurrency(totalPrice), copyValue: totalPrice.toString(), highlight: true),
                  _copyRow(ctx, 'Nội dung', content),
                  if (payload != null) ...[
                    const SizedBox(height: 4),
                    PaymentStatusPanel(
                      bookingIds: bookingIds,
                      fetch: FirestoreService.getBookingStatuses,
                      onPaid: () {
                        setPage(() => paid = true);
                        // Giữ dấu tích một lát rồi tự chuyển sang lịch đã đặt
                        Future.delayed(const Duration(seconds: 3), showBooked);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
                      FilledButton(
                        onPressed: showBooked,
                        style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDark),
                        child: const Text('Xem lịch đã đặt'),
                      ),
                    ],
                  ),
                ],
              ),
            );

            final Widget body;
            if (paid) {
              body = Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PaymentSuccessView(code: code, amount: _formatCurrency(totalPrice)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: showBooked,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDark),
                      child: const Text('Xem lịch đã đặt'),
                    ),
                  ],
                ),
              );
            } else if (wide) {
              body = IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: qrSide),
                    Expanded(flex: 7, child: infoSide),
                  ],
                ),
              );
            } else {
              body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [qrSide, infoSide]);
            }

            return Scaffold(
              backgroundColor: AppColors.bg,
              body: SafeArea(
                child: Column(
                  children: [
                    _buildFlowHeader(ctx, title: 'Chuyển khoản để giữ sân', step: 3),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(wide ? 24 : 12),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: paid ? 440 : 820),
                            child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: _cardDecoration(),
                              child: body,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ).then((_) {
      // Đóng trang thanh toán thì đọc lại bảng giờ để thấy các ô vừa giữ
      if (mounted && !movedToBooked) _loadExistingBookings();
    });
  }

  /// Một dòng thông tin chuyển khoản kèm nút "Sao chép".
  Widget _copyRow(BuildContext ctx, String label, String value, {String? copyValue, bool highlight = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: highlight ? 17 : 13.5,
                    fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
                    color: highlight ? AppColors.primaryDeep : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: copyValue ?? value));
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(content: Text('Đã sao chép $label'), duration: const Duration(seconds: 1)),
              );
            },
            style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: AppColors.primaryDark),
            child: const Text('Sao chép'),
          ),
        ],
      ),
    );
  }
}
