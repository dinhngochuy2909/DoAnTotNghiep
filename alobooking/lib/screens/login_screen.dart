import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_shell.dart';
import 'register_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await AuthService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (result.success) {
        // Vào giao diện khách hàng HomeScreen (Admin sẽ có thêm thanh quản trị bên trái)
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      } else {
        _showErrorSnackBar(result.message);
      }
    }
  }


  /// Hỏi email (điền sẵn ô đang nhập) rồi nhờ Firebase gửi thư đặt lại mật khẩu.
  Future<void> _handleForgotPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(initialEmail: _emailController.text.trim()),
    );
    if (email == null || !mounted) return;

    final result = await AuthService.sendPasswordReset(email);
    if (!mounted) return;
    if (!result.success) {
      _showErrorSnackBar(result.message);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  /// Mật khẩu không nằm trong mã nguồn: khai DEMO_ADMIN_EMAIL, DEMO_ADMIN_PASSWORD, DEMO_OWNER_PASSWORD trong
  /// `dart_defines.json`. Bản phát hành luôn nhận chuỗi rỗng nên không chứa các giá trị này.
  static const _adminEmail = kDebugMode ? String.fromEnvironment('DEMO_ADMIN_EMAIL') : '';
  static const _adminPassword = kDebugMode ? String.fromEnvironment('DEMO_ADMIN_PASSWORD') : '';
  static const _ownerPassword = kDebugMode ? String.fromEnvironment('DEMO_OWNER_PASSWORD') : '';
  static const _demoAccounts = [
    if (_adminEmail != '' && _adminPassword != '')
      (Icons.admin_panel_settings_outlined, 'Admin', _adminEmail, _adminPassword),
    if (_ownerPassword != '') (Icons.storefront_outlined, 'Chủ sân', 'chusan@alobooking.com', _ownerPassword),
  ];

  void _browseAsGuest() {
    AuthService.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Đăng nhập', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('Chào mừng bạn quay trở lại', style: TextStyle(fontSize: 14, color: AppColors.muted)),
            const SizedBox(height: 28),
            const AuthLabel('Email'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              style: const TextStyle(fontSize: 14, color: AppColors.ink),
              decoration: authInput('ban@email.com'),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng nhập email';
                if (!val.contains('@') || !val.contains('.')) return 'Email không hợp lệ';
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const AuthLabel('Mật khẩu'),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _handleForgotPassword,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                            fontFamily: AppTheme.fontFamily, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Quên mật khẩu?'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              autofillHints: const [AutofillHints.password],
              style: const TextStyle(fontSize: 14, color: AppColors.ink),
              onFieldSubmitted: (_) {
                if (!_isLoading) _handleLogin();
              },
              decoration: authInput(
                '••••••••',
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppColors.faint,
                    size: 20,
                  ),
                ),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng nhập mật khẩu';
                if (val.length < 6) return 'Mật khẩu ít nhất 6 ký tự';
                return null;
              },
            ),
            const SizedBox(height: 24),
            AuthSubmitButton(label: 'Đăng nhập', loading: _isLoading, onPressed: _handleLogin),
            const SizedBox(height: 14),
            AuthSwitchLine(
              question: 'Chưa có tài khoản?',
              action: 'Đăng ký ngay',
              onTap: () => Navigator.of(context).push(authRoute(const RegisterScreen())),
            ),
            Center(
              child: TextButton.icon(
                onPressed: _browseAsGuest,
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('Xem sân không cần đăng nhập'),
              ),
            ),
            // Điền nhanh tài khoản demo: chỉ khi chạy debug và đã khai mật khẩu trong dart_defines.json
            if (kDebugMode && _demoAccounts.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildDemoAccounts(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDemoAccounts() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tài khoản demo',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.body)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (icon, label, email, password) in _demoAccounts)
                ActionChip(
                  avatar: Icon(icon, size: 16, color: AppColors.primaryDark),
                  label: Text(label),
                  onPressed: () {
                    _emailController.text = email;
                    _passwordController.text = password;
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đặt lại mật khẩu'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Nhập email đã đăng ký. Chúng tôi gửi tới đó đường dẫn để bạn đặt mật khẩu mới.'),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('forgot-email'),
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
              onFieldSubmitted: (_) => _submit(),
              validator: (val) {
                final v = (val ?? '').trim();
                return v.contains('@') && v.contains('.') ? null : 'Email không hợp lệ';
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng')),
        FilledButton(key: const ValueKey('forgot-send'), onPressed: _submit, child: const Text('Gửi thư')),
      ],
    );
  }
}
