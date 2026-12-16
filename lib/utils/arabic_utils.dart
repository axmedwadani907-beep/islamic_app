/// Removes harakat/Quranic marks and unifies alef/yaa/taa-marbuta forms so
/// that a search typed without diacritics still matches vowelled text.
String normalizeArabic(String input) {
  final buf = StringBuffer();
  for (final r in input.runes) {
    // Tashkeel, superscript alef, Quranic annotation marks, tatweel.
    if ((r >= 0x064B && r <= 0x065F) ||
        r == 0x0670 ||
        (r >= 0x06D6 && r <= 0x06ED) ||
        r == 0x0640) {
      continue;
    }
    switch (r) {
      case 0x0671: // alef wasla
      case 0x0622: // alef madda
      case 0x0623: // alef hamza above
      case 0x0625: // alef hamza below
        buf.writeCharCode(0x0627);
        break;
      case 0x0649: // alef maqsura
        buf.writeCharCode(0x064A);
        break;
      default:
        buf.writeCharCode(r);
    }
  }
  return buf.toString();
}

/// Some APIs prepend the Bismillah to the first ayah of a surah. The app
/// shows the Bismillah as its own header, so strip it from the ayah text to
/// avoid showing it twice (and polluting search results).
String stripLeadingBismillah(String text) {
  const target = ['بسم', 'الله', 'الرحمن', 'الرحيم'];
  final words = text.trim().split(RegExp(r'\s+'));
  if (words.length <= target.length) return text;
  for (var i = 0; i < target.length; i++) {
    if (normalizeArabic(words[i]) != target[i]) return text;
  }
  return words.sublist(target.length).join(' ');
}
