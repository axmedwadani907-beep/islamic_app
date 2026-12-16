import 'package:diini_app/utils/arabic_utils.dart';
import 'package:diini_app/utils/hijri_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Hijri conversion is not a day early (1 Ramadan 1445 / 1446)', () {
    expect(hijriDate(DateTime(2024, 3, 11)), [1, 9, 1445]);
    expect(hijriDate(DateTime(2025, 3, 1)), [1, 9, 1446]);
  });

  test('Arabic search ignores diacritics', () {
    expect(
      normalizeArabic('الْحَمْدُ لِلَّهِ').contains(normalizeArabic('الحمد لله')),
      isTrue,
    );
  });

  test('Leading Bismillah is stripped, other text untouched', () {
    expect(stripLeadingBismillah('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ الٓمٓ'),
        'الٓمٓ');
    expect(stripLeadingBismillah('ذَٰلِكَ ٱلْكِتَـٰبُ لَا رَيْبَ'),
        'ذَٰلِكَ ٱلْكِتَـٰبُ لَا رَيْبَ');
  });
}
