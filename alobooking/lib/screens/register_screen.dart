import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_shell.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreeTerms = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreeTerms) {
      _showErrorSnackBar('Vui lòng đồng ý với điều khoản sử dụng');
      return;
    }

    setState(() => _isLoading = true);

    final result = await AuthService.register(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (result.success) {
        _showSuccessSnackBar(result.message);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      } else {
        _showErrorSnackBar(result.message);
      }
    }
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

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    bool obscure = false,
    VoidCallback? onToggleObscure,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthLabel(label),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscure,
            style: const TextStyle(fontSize: 14, color: AppColors.ink),
            decoration: authInput(
              hint,
              suffixIcon: onToggleObscure == null
                  ? null
                  : IconButton(
                      tooltip: obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                      onPressed: onToggleObscure,
                      icon: Icon(
                        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.faint,
                        size: 20,
                      ),
                    ),
            ),
            validator: validator,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700);
    return AuthShell(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Tạo tài khoản', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('Đăng ký để đặt sân nhanh chóng', style: TextStyle(fontSize: 14, color: AppColors.muted)),
            const SizedBox(height: 24),
            _field(
              label: 'Họ và tên',
              controller: _fullNameController,
              hint: 'Nguyễn Văn A',
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng nhập họ tên';
                if (val.length < 2) return 'Họ tên quá ngắn';
                return null;
              },
            ),
            _field(
              label: 'Email',
              controller: _emailController,
              hint: 'ban@email.com',
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng nhập email';
                if (!val.contains('@') || !val.contains('.')) return 'Email không hợp lệ';
                return null;
              },
            ),
            _field(
              label: 'Số điện thoại',
              controller: _phoneController,
              hint: '0987 654 321',
              keyboardType: TextInputType.phone,
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng nhập SĐT';
                if (val.length < 9) return 'SĐT không hợp lệ';
                return null;
              },
            ),
            _field(
              label: 'Mật khẩu',
              controller: _passwordController,
              hint: '••••••••',
              obscure: _obscurePassword,
              onToggleObscure: () => setState(() => _obscurePassword = !_obscurePassword),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng nhập mật khẩu';
                if (val.length < 6) return 'Mật khẩu ít nhất 6 ký tự';
                return null;
              },
            ),
            _field(
              label: 'Xác nhận mật khẩu',
              controller: _confirmPasswordController,
              hint: '••••••••',
              obscure: _obscureConfirm,
              onToggleObscure: () => setState(() => _obscureConfirm = !_obscureConfirm),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Vui lòng xác nhận mật khẩu';
                if (val != _passwordController.text) return 'Mật khẩu không khớp';
                return null;
              },
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: _agreeTerms,
                    onChanged: (val) => setState(() => _agreeTerms = val ?? false),
                    activeColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    side: const BorderSide(color: AppColors.faint),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _agreeTerms = !_agreeTerms),
                    child: const Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted),
                        children: [
                          TextSpan(text: 'Tôi đồng ý với '),
                          TextSpan(text: 'Điều khoản sử dụng', style: link),
                          TextSpan(text: ' và '),
                          TextSpan(text: 'Chính sách bảo mật', style: link),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AuthSubmitButton(label: 'Đăng ký', loading: _isLoading, onPressed: _handleRegister),
            const SizedBox(height: 14),
            AuthSwitchLine(
              question: 'Đã có tài khoản?',
              action: 'Đăng nhập',
              onTap: () => Navigator.of(context).pushReplacement(authRoute(const LoginScreen())),
            ),
          ],
        ),
      ),
    );
  }
}
