import 'package:flutter/material.dart';

final ValueNotifier<String> langNotifier = ValueNotifier('so');

class AppStrings {
  static String get code => langNotifier.value;

  static String tr(String so, String en, [String? ar]) {
    switch (code) {
      case 'en':
        return en;
      case 'ar':
        return ar ?? en;
      case 'so':
      default:
        return so;
    }
  }

  static String get navHome => tr('Hoy', 'Home', 'الرئيسية');
  static String get navQuran => tr('Quraan', 'Quran', 'القرآن');
  static String get navWorship => tr('Cibaado', 'Worship', 'العبادة');
  static String get navKnowledge => tr('Aqoon', 'Knowledge', 'المعرفة');
  static String get navMore => tr('Kale', 'More', 'المزيد');
}
