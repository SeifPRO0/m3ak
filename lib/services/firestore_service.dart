import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// خدمة مزامنة بيانات المستخدم وتفضيلات الوصول مع Cloud Firestore بشكل آمن للعمل دون اتصال.
class FirestoreService {
  FirestoreService._internal();
  static final FirestoreService instance = FirestoreService._internal();

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseFirestore? get _db {
    if (!isFirebaseReady) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  DocumentReference<Map<String, dynamic>>? _userDoc(String uid) {
    final db = _db;
    if (db == null || uid.trim().isEmpty) return null;
    return db.collection('users').doc(uid);
  }

  /// إنشاء ملف المستخدم في Firestore عند التسجيل الأول.
  Future<void> createUserProfile({
    required String uid,
    required String name,
    required String email,
    String selectedCategory = '',
    List<String> favorites = const [],
    bool largeText = false,
    bool highContrast = false,
    bool autoSpeak = true,
    bool notificationsEnabled = true,
  }) async {
    final doc = _userDoc(uid);
    if (doc == null) return;

    try {
      await doc.set({
        'uid': uid,
        'name': name.trim().isNotEmpty ? name.trim() : 'مستخدم سند',
        'email': email.trim(),
        'selectedCategory': selectedCategory,
        'favorites': favorites,
        'largeText': largeText,
        'highContrast': highContrast,
        'autoSpeak': autoSpeak,
        'notificationsEnabled': notificationsEnabled,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FirestoreService createUserProfile error: $e');
      }
    }
  }

  /// جلب بيانات ملف المستخدم من Firestore إن وُجدت.
  Future<Map<String, dynamic>?> fetchUserProfile(String uid) async {
    final doc = _userDoc(uid);
    if (doc == null) return null;

    try {
      final snapshot = await doc.get();
      return snapshot.data();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FirestoreService fetchUserProfile error: $e');
      }
      return null;
    }
  }

  /// تحديث بيانات الملف أو التفضيلات بشكل جزئي مع الحفاظ على updatedAt.
  Future<void> updateUserProfile({
    required String uid,
    required Map<String, dynamic> fields,
  }) async {
    final doc = _userDoc(uid);
    if (doc == null) return;

    try {
      await doc.update({
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FirestoreService updateUserProfile error: $e');
      }
    }
  }
}
