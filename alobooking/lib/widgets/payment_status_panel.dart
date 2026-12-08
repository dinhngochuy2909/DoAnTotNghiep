import 'dart:async';

import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/log.dart';
import '../theme/app_theme.dart';

/// Trạng thái của lần thanh toán đang theo dõi.
enum PaymentState { waiting, paid, cancelled, timedOut }

/// Đọc trạng thái các đơn theo mã; trả về null nếu chưa đọc được (mất mạng...).
typedef StatusFetcher = Future<List<String>?> Function(List<String> bookingIds);

/// Theo dõi đơn vừa đặt cho tới khi được xác nhận đã nhận tiền.
///
/// Ứng dụng không tự khẳng định đã thanh toán: chỉ khi trạng thái đơn trên cơ sở dữ liệu chuyển sang
/// "Đã xác nhận" (máy nhận thông báo SePay, hoặc chủ sân/quản trị viên xác nhận) mới báo thành công.
class PaymentStatusPanel extends StatefulWidget {
  final List<String> bookingIds;
  final StatusFetcher fetch;
  final VoidCallback onPaid;
  final Duration interval;
  final Duration timeout;

  const PaymentStatusPanel({
    super.key,
    required this.bookingIds,
    required this.fetch,
    required this.onPaid,
    this.interval = const Duration(seconds: 4),
    this.timeout = const Duration(minutes: FirestoreService.holdMinutes),
  });

  /// Từ danh sách trạng thái: tất cả đã xác nhận thì xong; có đơn bị hủy thì dừng.
  static PaymentState stateOf(List<String> statuses, int expected) {
    if (statuses.any((s) => s == 'Đã hủy')) return PaymentState.cancelled;
    final done = statuses.where((s) => s == 'Đã xác nhận' || s == 'Hoàn thành').length;
    return expected > 0 && done == expected ? PaymentState.paid : PaymentState.waiting;
  }

  @override
  State<PaymentStatusPanel> createState() => _PaymentStatusPanelState();
}

class _PaymentStatusPanelState extends State<PaymentStatusPanel> {
  Timer? _timer;
  PaymentState _state = PaymentState.waiting;
  Duration _waited = Duration.zero;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    _waited += widget.interval;
    if (_busy) return;
    _busy = true;
    List<String>? statuses;
    try {
      statuses = await widget.fetch(widget.bookingIds);
    } catch (e) {
      logError('payment_status_panel._poll', e);
      statuses = null;
    }
    _busy = false;
    if (!mounted || _state != PaymentState.waiting) return;

    var next = statuses == null ? PaymentState.waiting : PaymentStatusPanel.stateOf(statuses, widget.bookingIds.length);
    if (next == PaymentState.waiting && _waited >= widget.timeout) next = PaymentState.timedOut;
    if (next == PaymentState.waiting) return;

    _timer?.cancel();
    setState(() => _state = next);
    if (next == PaymentState.paid) widget.onPaid();
  }

  @override
  Widget build(BuildContext context) {
    final (Color color, Color fill, Widget leading, String text) = switch (_state) {
      PaymentState.waiting => (
          AppColors.primaryDeep,
          AppColors.primarySoft,
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.primaryDeep)),
          'Đang chờ tiền về… Màn hình tự báo thành công khi nhận được, không cần bấm gì.',
        ),
      PaymentState.paid => (
          const Color(0xFF166534),
          AppColors.successSoft,
          const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 22),
          'Đã nhận được thanh toán.',
        ),
      PaymentState.cancelled => (
          const Color(0xFFB91C1C),
          AppColors.dangerSoft,
          const Icon(Icons.cancel_outlined, color: Color(0xFFB91C1C), size: 20),
          'Đơn đã bị hủy. Nếu bạn đã chuyển tiền, hãy liên hệ chủ sân.',
        ),
      PaymentState.timedOut => (
          const Color(0xFFB45309),
          const Color(0xFFFFFBEB),
          const Icon(Icons.schedule_rounded, color: Color(0xFFB45309), size: 20),
          'Chưa nhận được thanh toán trong thời gian giữ chỗ nên đơn sẽ được hủy. Nếu bạn đã chuyển tiền, hãy liên hệ chủ sân.',
        ),
    };
    return Container(
      key: ValueKey('payment-${_state.name}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color, height: 1.35))),
        ],
      ),
    );
  }
}

/// Đồng hồ đếm ngược thời gian giữ chỗ.
class HoldCountdown extends StatefulWidget {
  final DateTime deadline;

  const HoldCountdown({super.key, required this.deadline});

  @override
  State<HoldCountdown> createState() => _HoldCountdownState();
}

class _HoldCountdownState extends State<HoldCountdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final millis = widget.deadline.difference(DateTime.now()).inMilliseconds;
    final seconds = millis <= 0 ? 0 : (millis / 1000).ceil();
    final over = seconds == 0;
    final color = over ? const Color(0xFFB91C1C) : AppColors.primaryDeep;
    final clock = '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: over ? AppColors.dangerSoft : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            over ? 'Hết thời gian giữ chỗ' : 'Giữ chỗ còn $clock',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

/// Màn báo thành công: dấu tích xanh lớn.
class PaymentSuccessView extends StatelessWidget {
  final String code;
  final String amount;

  const PaymentSuccessView({super.key, required this.code, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('payment-success'),
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: const Icon(Icons.check_circle_rounded, size: 96, color: AppColors.success),
        ),
        const SizedBox(height: 14),
        const Text('Đặt sân thành công!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.success)),
        const SizedBox(height: 8),
        Text('Đã nhận $amount cho đơn $code.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 4),
        const Text('Đang chuyển đến lịch đã đặt…', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}
