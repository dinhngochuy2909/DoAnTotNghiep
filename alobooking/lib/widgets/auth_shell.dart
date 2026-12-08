import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_top_nav.dart';

/// Khung chung của màn đăng nhập và đăng ký: máy tính chia đôi (ảnh sân phủ xanh bên trái, biểu mẫu bên phải),
/// điện thoại đặt ảnh thành dải đầu trang rồi tới biểu mẫu.
class AuthShell extends StatelessWidget {
  final Widget child;

  const AuthShell({super.key, required this.child});

  static const _photo = 'assets/venues/badminton/06.jpg';
  static const _headline = 'Đặt sân thể thao thông minh';
  static const _intro = 'Tìm sân cầu lông, pickleball, bóng đá, tennis và bóng rổ tại Hà Nội chỉ trong vài chạm.';
  static const _benefits = [
    (Icons.calendar_month_rounded, 'Xem giờ trống theo từng sân'),
    (Icons.qr_code_2_rounded, 'Chuyển khoản VietQR, tự xác nhận'),
    (Icons.smart_toy_outlined, 'Trợ lý AI gợi ý sân'),
  ];

  @override
  Widget build(BuildContext context) {
    final form = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (_, t, content) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: content),
      ),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: child),
    );

    // Điện thoại xoay ngang đủ rộng nhưng quá thấp cho khung chia đôi: dùng bố cục xếp dọc
    final split = AppNav.isWide(context) && MediaQuery.sizeOf(context).height >= 600;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: split
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _panel(tall: true)),
                Expanded(
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(padding: const EdgeInsets.all(32), child: form),
                    ),
                  ),
                ),
              ],
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _panel(tall: false),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                    child: Center(child: form),
                  ),
                ],
              ),
            ),
    );
  }

  /// Ảnh sân phủ lớp xanh đậm; bản máy tính thêm ba lợi ích và dòng bản quyền.
  Widget _panel({required bool tall}) {
    const white = Colors.white;
    final text = Column(
      mainAxisSize: tall ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandMark(onDark: true),
        if (tall) const Spacer() else const SizedBox(height: 28),
        Text(
          _headline,
          style: TextStyle(fontSize: tall ? 34 : 22, height: 1.25, fontWeight: FontWeight.w800, color: white),
        ),
        const SizedBox(height: 10),
        Text(
          _intro,
          style: TextStyle(fontSize: tall ? 15 : 13, height: 1.5, color: white.withValues(alpha: 0.85)),
        ),
        if (tall) ...[
          const SizedBox(height: 28),
          for (final (icon, label) in _benefits)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(icon, size: 18, color: white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(label,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: white)),
                  ),
                ],
              ),
            ),
          const Spacer(),
          Text('© 2026 AloBooking Hà Nội', style: TextStyle(fontSize: 12, color: white.withValues(alpha: 0.7))),
        ],
      ],
    );

    return Stack(
      fit: tall ? StackFit.expand : StackFit.loose,
      children: [
        Positioned.fill(
          child: Image.asset(
            _photo,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.primaryDeep),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryDeep.withValues(alpha: 0.9),
                  AppColors.primaryDark.withValues(alpha: 0.68),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(padding: EdgeInsets.all(tall ? 48 : 24), child: text),
        ),
      ],
    );
  }
}

/// Nhãn phía trên ô nhập.
class AuthLabel extends StatelessWidget {
  final String text;

  const AuthLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink));
}

InputDecoration authInput(String hint, {Widget? suffixIcon}) {
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(AppColors.line),
    focusedBorder: border(AppColors.primaryDark, 1.5),
    errorBorder: border(AppColors.danger),
    focusedErrorBorder: border(AppColors.danger, 1.5),
  );
}

/// Nút chính của biểu mẫu (xanh đậm), hiện vòng xoay khi đang gửi.
class AuthSubmitButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;

  const AuthSubmitButton({super.key, required this.label, required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDeep,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primaryDeep.withValues(alpha: 0.6),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Dòng "Chưa có tài khoản? Đăng ký ngay" (và chiều ngược lại).
class AuthSwitchLine extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onTap;

  const AuthSwitchLine({super.key, required this.question, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(0, 36),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// Chuyển qua lại giữa đăng nhập và đăng ký: mờ dần, vì nửa ảnh bên trái giữ nguyên.
Route<void> authRoute(Widget screen) => PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => screen,
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 250),
    );
