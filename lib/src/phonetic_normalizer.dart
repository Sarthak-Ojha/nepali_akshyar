/// Phonetic normalizer for Nepali (Devanagari) text.
///
/// Provides tolerant comparison/search by mapping commonly confused Devanagari letters
/// to one canonical form. This normalization is intended for INTERNAL comparison/search
/// only and should NOT be used to rewrite displayed text, as it may change the visual
/// representation of words.
///
/// Phonetic normalization maps the following commonly confused Devanagari letters
/// to their canonical forms (based on verified rune values from the project):
///
/// - ई (U+0908, long e) → इ (U+0907, short e)
/// - ऊ (U+090A, long o/ū) → उ (U+0909, short o/u)
/// - श (U+0936, cerebral s) → स (U+0938, simple s)
/// - ष (U+0937, cerebral s) → स (U+0938, simple s)
/// - व (U+0935) → ब (U+092C)  va → ba
/// - ँ (U+0901, chandrabindu) →ं (U+0902, anusvara)
///
/// [normalize]: Use for internal comparison/search only, never for display text.
String normalize(String text) {
  // 1. Trim and collapse repeated whitespace to a single space.
  var result = text.trim();
  result = result.replaceAll(RegExp(r'\s+'), ' ');

  // 2. Map commonly confused Devanagari letters to canonical form.
  //    We iterate runes to handle multi-byte characters correctly.
  final runes = result.runes.toList();
  final normalizedRunes = <int>[];

  for (int i = 0; i < runes.length; i++) {
    final r = runes[i];
    // Apply the normalization mapping.
    final normalized = _mapToCanonical(r);
    if (normalized != r) {
      normalizedRunes.add(normalized);
    } else {
      normalizedRunes.add(r);
    }
  }

  // Convert runes back to string.
  final resultStr = String.fromCharCodes(normalizedRunes);
  return resultStr;
}

/// Map a single rune to its canonical form for phonetic normalization.
/// Returns the original rune if no mapping applies.
int _mapToCanonical(int rune) {
  // Mapping table for commonly confused Devanagari letters,
  // using the actual rune values verified from the project:
  // - 0x0908 = ई (long e) → 0x0907 = इ (short e)
  // - 0x090A = ऊ (long o/ū) → 0x0909 = उ (short o/u)
  // - 0x0936 = श (cerebral s) → 0x0938 = स (simple s)
  // - 0x0937 = ष (cerebral s) → 0x0938 = स (simple s)
  // - 0x0935 = व (va) → 0x092C = ब (ba)
  // - 0x0901 = ँ (chandrabindu) → 0x0902 =ं (anusvara)

  switch (rune) {
    case 0x0908: // ई (long e)
      return 0x0907; // इ (short e)
    case 0x090A: // ऊ (long o/ū)
      return 0x0909; // उ (short o/u)
    case 0x0942: // ू (dirgha u-matra)
      return 0x0941; // ु (hrasva u-matra)
    case 0x0936: // श (cerebral s)
      return 0x0938; // स (simple s)
    case 0x0937: // ष (cerebral s)
      return 0x0938; // स (simple s)
    case 0x0935: // व (va)
      return 0x092C; // ब (ba)
    case 0x0901: // ँ (chandrabindu)
      return 0x0902; //ं (anusvara)
    default:
      return rune; // no mapping
  }
}

// For unit testing and documentation.
/// The normalization mapping table used by [normalize].
/// Maps commonly confused Devanagari letters to their canonical form.
///
/// | Original Rune | Original Character | Canonical Rune | Canonical Character |
/// |--------------|-------------------|----------------|---------------------|
/// | 0x0908       | ई (long e)        | 0x0907         | इ (short e)         |
/// | 0x090A       | ऊ (long o/ū)      | 0x0909         | उ (short o/u)       |
/// | 0x0936       | श (cerebral s)    | 0x0938         | स (simple s)        |
/// | 0x0937       | ष (cerebral s)    | 0x0938         | स (simple s)        |
/// | 0x0935       | व (va)            | 0x092C         | ब (ba)              |
/// | 0x0901       | ँ (chandrabindu)  | 0x0902         |ं (anusvara)         ///
final Map<int, int> normalizationMap = {
  0x0908: 0x0907, // ई → इ
  0x090A: 0x0909, // ऊ → उ
  0x0936: 0x0938, // श → स
  0x0937: 0x0938, // ष → स
  0x0935: 0x092C, // व → ब
  0x0901: 0x0902, // ँ →ं
};

// End of module
