import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/sanad_logo.dart';
import 'category_selection_screen.dart';
import 'home_screen.dart';

/// Screen 3: Login Screen (تسجيل الدخول) matching the reference design.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;
  bool _isRegisterMode = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Cairo'),
        ),
        backgroundColor: isError ? Colors.red.shade700 : AppColors.primaryDark,
      ),
    );
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('يرجى إدخال البريد الإلكتروني وكلمة المرور.', isError: true);
      return;
    }
    if (_isRegisterMode && name.isEmpty) {
      _showMessage('يرجى إدخال الاسم الكامل.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = _isRegisterMode
          ? await AuthService.instance.registerWithEmail(
              name: name,
              email: email,
              password: password,
            )
          : await AuthService.instance.signInWithEmail(
              email: email,
              password: password,
            );

      if (!mounted) return;

      if (!result.success || result.user == null) {
        _showMessage(
          result.errorMessage ?? 'تعذّر إتمام العملية. يرجى المحاولة مرة أخرى.',
          isError: true,
        );
        return;
      }

      final user = result.user!;
      final state = AppState.instance;
      if (_isRegisterMode) {
        await state.setUserProfile(name: name, email: email);
        await FirestoreService.instance.createUserProfile(
          uid: user.uid,
          name: name,
          email: email,
          selectedCategory: state.selectedCategory,
          favorites: state.favorites.toList(),
          largeText: state.largeText,
          highContrast: state.highContrast,
          autoSpeak: state.autoSpeak,
          notificationsEnabled: state.notificationsEnabled,
        );
      } else {
        final profile = await FirestoreService.instance.fetchUserProfile(user.uid);
        final resolvedName = (profile?['name'] as String?)?.trim().isNotEmpty == true
            ? (profile!['name'] as String).trim()
            : (user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : state.userName);
        await state.setUserProfile(name: resolvedName, email: user.email ?? email);
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CategorySelectionScreen()),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showMessage('أدخل بريدك الإلكتروني أولاً لاستعادة كلمة المرور.', isError: true);
      return;
    }
    final result = await AuthService.instance.sendPasswordReset(email);
    if (result.success) {
      _showMessage('تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني.');
    } else {
      _showMessage(
        result.errorMessage ?? 'تعذّر إرسال رابط استعادة كلمة المرور.',
        isError: true,
      );
    }
  }

  void _continueAsGuest() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6F7FC), Color(0xFFEEF2FA)],
          ),
        ),
        child: SafeArea(
          child: Responsive.constrain(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: r.horizontalPadding + 6,
                vertical: r.gap(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: r.gap(10)),
                  Center(
                    child: SanadLogo(
                      size: r.isCompact ? 68 : 80,
                      showText: true,
                    ),
                  ),
                  SizedBox(height: r.gap(16)),
                  Text(
                    _isRegisterMode ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: r.sp(22),
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isRegisterMode
                        ? 'أنشئ حسابك للاستفادة من جميع خدمات سند'
                        : 'سجل دخولك للاستفادة من جميع\nخدمات التطبيق',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: r.sp(13),
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: r.gap(22)),

                  if (_isRegisterMode) ...[
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(fontFamily: 'Cairo'),
                      decoration: const InputDecoration(
                        hintText: 'الاسم الكامل',
                        prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.purple),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(fontFamily: 'Cairo'),
                    decoration: const InputDecoration(
                      hintText: 'البريد الإلكتروني',
                      prefixIcon: Icon(Icons.mail_outline_rounded, color: AppColors.purple),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      hintText: 'كلمة المرور',
                      prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.purple),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  SizedBox(height: r.gap(18)),

                  // Main Login / Register Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isRegisterMode ? 'إنشاء الحساب' : 'دخول',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: r.gap(14)),

                  // Divider with "أو"
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'أو',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: r.sp(13),
                          ),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  SizedBox(height: r.gap(14)),

                  // Toggle register / login
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _isRegisterMode = !_isRegisterMode),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    icon: Icon(
                      _isRegisterMode
                          ? Icons.login_rounded
                          : Icons.person_add_alt_1_rounded,
                      size: 20,
                    ),
                    label: Text(
                      _isRegisterMode ? 'لديك حساب؟ تسجيل الدخول' : 'إنشاء حساب جديد',
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Continue as guest
                  OutlinedButton.icon(
                    onPressed: _continueAsGuest,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    icon: const Icon(Icons.person_outline_rounded, size: 20),
                    label: const Text('متابعة كضيف'),
                  ),
                  SizedBox(height: r.gap(10)),

                  if (!_isRegisterMode)
                    Center(
                      child: TextButton(
                        onPressed: _isLoading ? null : _handleForgotPassword,
                        child: const Text(
                          'نسيت كلمة المرور؟',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
