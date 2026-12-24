import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// نتيجة عملية مصادقة آمنة للعرض في الواجهة العربية.
class AuthResult {
  const AuthResult({required this.success, this.user, this.errorMessage});

  final bool success;
  final User? user;
  final String? errorMessage;
}

/// خدمة المصادقة عبر Firebase Auth (البريد الإلكتروني وكلمة المرور) مع دعم العمل دون اتصال.
class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth {
    if (!isFirebaseReady) return null;
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream<User?>.empty();

  User? get currentUser => _auth?.currentUser;

  /// تسجيل الدخول بالبريد الإلكتروني وكلمة المرور.
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'خدمة الحساب غير متاحة حالياً. يمكنك المتابعة كضيف.',
      );
    }

    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return AuthResult(success: true, user: credential.user);
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('AuthService signIn error (${e.code}): ${e.message}');
      }
      return AuthResult(success: false, errorMessage: _mapError(e.code));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AuthService signIn unexpected error: $e');
      }
      return const AuthResult(
        success: false,
        errorMessage: 'تعذّر تسجيل الدخول حالياً. تحقق من الاتصال بالإنترنت.',
      );
    }
  }

  /// إنشاء حساب جديد بالبريد الإلكتروني وكلمة المرور.
  Future<AuthResult> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'خدمة الحساب غير متاحة حالياً. يمكنك المتابعة كضيف.',
      );
    }

    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null && name.trim().isNotEmpty) {
        await user.updateDisplayName(name.trim());
      }
      return AuthResult(success: true, user: user);
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('AuthService register error (${e.code}): ${e.message}');
      }
      return AuthResult(success: false, errorMessage: _mapError(e.code));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AuthService register unexpected error: $e');
      }
      return const AuthResult(
        success: false,
        errorMessage: 'تعذّر إنشاء الحساب حالياً. تحقق من الاتصال بالإنترنت.',
      );
    }
  }

  /// إرسال رابط استعادة كلمة المرور.
  Future<AuthResult> sendPasswordReset(String email) async {
    final auth = _auth;
    if (auth == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'خدمة استعادة كلمة المرور غير متاحة حالياً.',
      );
    }

    try {
      await auth.sendPasswordResetEmail(email: email.trim());
      return const AuthResult(success: true);
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('AuthService reset error (${e.code}): ${e.message}');
      }
      return AuthResult(success: false, errorMessage: _mapError(e.code));
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'تعذّر إرسال رابط الاستعادة حالياً.',
      );
    }
  }

  /// تسجيل الخروج بأمان.
  Future<void> signOut() async {
    try {
      await _auth?.signOut();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AuthService signOut error: $e');
      }
    }
  }

  String _mapError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة.';
      case 'user-disabled':
        return 'تم تعطيل هذا الحساب.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      case 'email-already-in-use':
        return 'هذا البريد الإلكتروني مستخدم بالفعل.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت. يمكنك المتابعة كضيف.';
      case 'too-many-requests':
        return 'محاولات كثيرة جداً. يرجى المحاولة لاحقاً.';
      default:
        return 'حدث خطأ أثناء المصادقة. يرجى المحاولة مرة أخرى.';
    }
  }
}
