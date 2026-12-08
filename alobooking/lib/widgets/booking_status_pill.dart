import 'package:flutter/material.dart';

import '../services/booking_state.dart';
import '../theme/app_theme.dart';

/// Nhãn trạng thái đơn đặt sân: xanh lá đã xác nhận, vàng chờ xác nhận, xám hoàn thành, đỏ đã hủy.
class BookingStatusPill extends StatelessWidget {
  final BookingState state;

  const BookingStatusPill(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    final (text, background, color) = switch (state) {
      BookingState.pending => ('Chờ xác nhận', const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      BookingState.upcoming => ('Đã xác nhận', AppColors.successSoft, const Color(0xFF15803D)),
      BookingState.completed => ('Đã hoàn thành', AppColors.lineSoft, AppColors.body),
      BookingState.cancelled => ('Đã hủy', AppColors.dangerSoft, const Color(0xFFB91C1C)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
