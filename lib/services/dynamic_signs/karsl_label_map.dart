import 'dart:convert';
import 'package:flutter/services.dart';

/// Single KArSL sign class entry
class KArslSignClass {
  final int index;
  final String id;
  final String nameAr;
  final String nameEn;

  const KArslSignClass({
    required this.index,
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  factory KArslSignClass.fromJson(Map<String, dynamic> json) {
    return KArslSignClass(
      index: json['index'] as int,
      id: json['id'] as String,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String,
    );
  }
}

/// Helper and lookup service for KArSL 27 daily dynamic sign vocabulary
class KArslLabelMap {
  static const List<KArslSignClass> defaultClasses = [
    KArslSignClass(index: 0, id: "0080", nameAr: "وجه", nameEn: "Face"),
    KArslSignClass(index: 1, id: "0088", nameAr: "قلب", nameEn: "heart"),
    KArslSignClass(index: 2, id: "0089", nameAr: "حواس خمس", nameEn: "five senses"),
    KArslSignClass(index: 3, id: "0092", nameAr: "مستشفى", nameEn: "hospital"),
    KArslSignClass(index: 4, id: "0100", nameAr: "صيدلية", nameEn: "pharmacy"),
    KArslSignClass(index: 5, id: "0113", nameAr: "زكام", nameEn: "cold"),
    KArslSignClass(index: 6, id: "0115", nameAr: "صداع", nameEn: "headache"),
    KArslSignClass(index: 7, id: "0116", nameAr: "ألم", nameEn: "pain"),
    KArslSignClass(index: 8, id: "0117", nameAr: "حمى", nameEn: "fever"),
    KArslSignClass(index: 9, id: "0120", nameAr: "مغص", nameEn: "colic"),
    KArslSignClass(index: 10, id: "0130", nameAr: "حساسية", nameEn: "allergy"),
    KArslSignClass(index: 11, id: "0131", nameAr: "حكة / هرش", nameEn: "itch"),
    KArslSignClass(index: 12, id: "0132", nameAr: "دواء", nameEn: "medicine"),
    KArslSignClass(index: 13, id: "0134", nameAr: "مريض / مرض", nameEn: "sick"),
    KArslSignClass(index: 14, id: "0150", nameAr: "إنتشار", nameEn: "spread"),
    KArslSignClass(index: 15, id: "0159", nameAr: "معافى", nameEn: "healthy"),
    KArslSignClass(index: 16, id: "0160", nameAr: "يأكل", nameEn: "eat"),
    KArslSignClass(index: 17, id: "0161", nameAr: "يشرب", nameEn: "drink"),
    KArslSignClass(index: 18, id: "0162", nameAr: "ينام", nameEn: "sleep"),
    KArslSignClass(index: 19, id: "0163", nameAr: "يستيقظ", nameEn: "wake up"),
    KArslSignClass(index: 20, id: "0164", nameAr: "يسمع", nameEn: "hear"),
    KArslSignClass(index: 21, id: "0165", nameAr: "يسكت", nameEn: "silence"),
    KArslSignClass(index: 22, id: "0166", nameAr: "يشم", nameEn: "inhale"),
    KArslSignClass(index: 23, id: "0167", nameAr: "يصعد", nameEn: "rise"),
    KArslSignClass(index: 24, id: "0168", nameAr: "ينزل", nameEn: "descend"),
    KArslSignClass(index: 25, id: "0169", nameAr: "يفتح", nameEn: "open"),
    KArslSignClass(index: 26, id: "0170", nameAr: "يقفل ( يغلق )", nameEn: "close"),
  ];

  static List<KArslSignClass> _classes = defaultClasses;
  static bool _isLoaded = false;

  static List<KArslSignClass> get classes => _classes;
  static List<String> get arabicVocabulary => _classes.map((c) => c.nameAr).toList();

  /// Loads label map from asset JSON if available, otherwise keeps built-in default
  static Future<void> load({String assetPath = 'assets/karsl_label_map.json'}) async {
    if (_isLoaded) return;
    try {
      final jsonStr = await rootBundle.loadString(assetPath);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final list = (data['classes'] as List)
          .map((item) => KArslSignClass.fromJson(item as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        _classes = list;
      }
      _isLoaded = true;
    } catch (_) {
      // Offline fallback: defaultClasses are already loaded
      _classes = defaultClasses;
      _isLoaded = true;
    }
  }

  static String getArabicNameByIndex(int index) {
    if (index >= 0 && index < _classes.length) {
      return _classes[index].nameAr;
    }
    return "غير معروف";
  }

  static String getArabicNameById(String id) {
    final normalized = id.padLeft(4, '0');
    final found = _classes.where((c) => c.id == normalized);
    if (found.isNotEmpty) {
      return found.first.nameAr;
    }
    return normalized;
  }

  static String getEnglishNameByIndex(int index) {
    if (index >= 0 && index < _classes.length) {
      return _classes[index].nameEn;
    }
    return "Unknown";
  }

  static KArslSignClass? getClassById(String id) {
    final normalized = id.padLeft(4, '0');
    final found = _classes.where((c) => c.id == normalized);
    return found.isNotEmpty ? found.first : null;
  }
}
