import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight global UI state for accessibility preferences, user profile,
/// favorites, and recent activity.
class AppState extends ChangeNotifier {
  static final AppState instance = AppState._internal();
  AppState._internal();

  bool _largeText = false;
  bool _highContrast = false;
  bool _autoSpeak = true;
  bool _notificationsEnabled = true;
  String _userName = 'مريم أحمد';
  String _userEmail = '';
  String _selectedCategory = '';
  final Set<String> _favorites = {'لغة الإشارة', 'المساعد الذكي'};
  final List<String> _recentActivity = [
    'فتح لغة الإشارة',
    'تصفح دليل الخدمات',
    'محادثة مع المساعد الذكي',
  ];

  bool get largeText => _largeText;
  bool get highContrast => _highContrast;
  bool get autoSpeak => _autoSpeak;
  bool get notificationsEnabled => _notificationsEnabled;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get selectedCategory => _selectedCategory;
  Set<String> get favorites => Set.unmodifiable(_favorites);
  List<String> get recentActivity => List.unmodifiable(_recentActivity);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _largeText = prefs.getBool('sanad_large_text') ?? false;
      _highContrast = prefs.getBool('sanad_high_contrast') ?? false;
      _autoSpeak = prefs.getBool('sanad_auto_speak') ?? true;
      _notificationsEnabled = prefs.getBool('sanad_notifications') ?? true;
      _userName = prefs.getString('sanad_user_name') ?? 'مريم أحمد';
      _userEmail = prefs.getString('sanad_user_email') ?? '';
      _selectedCategory = prefs.getString('sanad_category') ?? '';
      final savedFavs = prefs.getStringList('sanad_favorites');
      if (savedFavs != null) {
        _favorites
          ..clear()
          ..addAll(savedFavs);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setLargeText(bool value) async {
    _largeText = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sanad_large_text', value);
    } catch (_) {}
  }

  Future<void> setHighContrast(bool value) async {
    _highContrast = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sanad_high_contrast', value);
    } catch (_) {}
  }

  Future<void> setAutoSpeak(bool value) async {
    _autoSpeak = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sanad_auto_speak', value);
    } catch (_) {}
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sanad_notifications', value);
    } catch (_) {}
  }

  Future<void> setUserProfile({required String name, String? email}) async {
    if (name.trim().isNotEmpty) {
      _userName = name.trim();
    }
    if (email != null) {
      _userEmail = email.trim();
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sanad_user_name', _userName);
      await prefs.setString('sanad_user_email', _userEmail);
    } catch (_) {}
  }

  Future<void> setCategory(String category) async {
    _selectedCategory = category;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sanad_category', category);
    } catch (_) {}
  }

  Future<void> toggleFavorite(String item) async {
    if (_favorites.contains(item)) {
      _favorites.remove(item);
    } else {
      _favorites.add(item);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('sanad_favorites', _favorites.toList());
    } catch (_) {}
  }

  void logActivity(String title) {
    _recentActivity.remove(title);
    _recentActivity.insert(0, title);
    if (_recentActivity.length > 10) {
      _recentActivity.removeLast();
    }
  }
}
