/// Akshyar (syllable) splitter for Nepali (Devanagari) text.
///
/// Groups code points into true Nepali syllables respecting mātrā (vowel signs),
/// halanta conjuncts (क्ष, त्र, ज्ञ, etc.), anusvāra (ँ), visarga (ः), and independent vowels.
///
/// Algorithm: scan runes left-to-right. Each syllable starts with a base consonant
/// (ka→ha range) or an independent vowel. Following dependent vowel signs (matra)
/// are attached to the current syllable. If a halanta/virama (्) is found, the next
/// consonant conjunct is included in the same syllable, and any subsequent vowel signs
/// attach to the conjunct. Independent vowels form their own syllable. A run of Latin
/// letters stays together as one token. Spaces separate words and are omitted from the result.
///
/// [roundTrip]: Joining the syllables with "" must reproduce the original trimmed word.
List<String> split(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return [];

  // Split on spaces; each word is processed separately, spaces are omitted from result.
  final parts = trimmed.split(' ');
  final syllables = <String>[];

  for (final part in parts) {
    if (part.isEmpty) continue;

    // A run of Latin letters (A-Za-z) stays together as one token.
    if (_isLatinRun(part)) {
      syllables.add(part);
      continue;
    }

    // Process Devanagari (and mixed) text into syllables.
    final wordSyllables = _splitDevanagari(part);
    syllables.addAll(wordSyllables);
  }

  return syllables;
}

/// True if [rune] is a Latin letter (A–Z or a–z).
bool _isLatinRune(int rune) =>
    (rune >= 0x0041 && rune <= 0x005A) || (rune >= 0x0061 && rune <= 0x007A);

/** Whether the entire [word] consists only of Latin letters and spaces. */
bool _isLatinRun(String word) {
  for (final rune in word.runes) {
    if (!_isLatinRune(rune) && rune != 0x0020) return false;
  }
  return true;
}

/// Split a single Devanagari word into syllables.
List<String> _splitDevanagari(String word) {
  final runes = word.runes.toList();
  final syllables = <String>[];
  int i = 0;

  while (i < runes.length) {
    final rune = runes[i];

    // --- Independent vowel (standalone, e.g. अ, आ, इ,ई, उ,ऊ, ए,ऐ, ओ, औ) ---
    if (_isIndependentVowel(rune)) {
      syllables.add(String.fromCharCode(rune));
      i++;
      continue;
    }

    // --- Consonant (ka→ha range, U+0915 to U+0939) ---
    if (_isConsonant(rune)) {
      // Build syllable: consonant + dependent matras + optional halanta+conjunct+matra
      final syllable = _buildSyllable(runes, i);
      syllables.add(syllable);
      // Advance i past all consumed runes.
      // The syllable was built starting at runes[startI]; count how many runes it consumed.
      i = _consumedRuneCount(runes, i, syllable);
      continue;
    }

    // --- Halanta / Virama (्) — standalone, not followed by a consonant ---
    if (_isHalanta(rune)) {
      // orphan virama — skip it
      i++;
      continue;
    }

    // --- Visarga (ः) / Anusvāra (ँ) — attach to previous syllable ---
    if (_isVisargaOrAnusvara(rune)) {
      if (syllables.isNotEmpty) {
        syllables[syllables.length - 1] += String.fromCharCode(rune);
      } else {
        syllables.add(String.fromCharCode(rune));
      }
      i++;
      continue;
    }

    // --- Unknown / other character — start a new syllable with just this rune ---
    syllables.add(String.fromCharCode(rune));
    i++;
  }

  return syllables;
}

/// Build one syllable starting from a consonant at position [i] in [runes].
/// Returns the syllable string. The caller must advance [i] by
/// [_consumedRuneCount(runes, i, syllable)].
String _buildSyllable(List<int> runes, int i) {
  final sb = StringBuffer();
  sb.writeCharCode(runes[i]); // consonant base

  // Check if the very next rune is a halanta (virama/्).
  if (i + 1 < runes.length && _isHalanta(runes[i + 1])) {
    // Consonant + virama + following material.
    sb.writeCharCode(runes[i + 1]); // halanta ्

    // Check for following consonant (conjunct) and its vowel signs.
    int j = i + 2;
    if (j < runes.length && _isConsonant(runes[j])) {
      sb.writeCharCode(runes[j]); // conjunct consonant
      j++;

      // Add any vowel signs after the conjunct.
      while (j < runes.length && _isDependentVowelSign(runes[j])) {
        sb.writeCharCode(runes[j]);
        j++;
      }
    }

    // Check for 0x093E (ॉ, vowel sign short o) spanning the following consonant.
    if (j < runes.length && runes[j] == 0x093E) {
      sb.writeCharCode(runes[j]);
      j++;
      if (j < runes.length && _isConsonant(runes[j])) {
        sb.writeCharCode(runes[j]);
        j++;
        while (j < runes.length && _isDependentVowelSign(runes[j])) {
          sb.writeCharCode(runes[j]);
          j++;
        }
      }
    }

    return sb.toString();
  }

  // No halanta immediately after: consume direct dependent vowel signs (matra).
  int matraPos = i + 1;
  while (matraPos < runes.length && _isDependentVowelSign(runes[matraPos])) {
    sb.writeCharCode(runes[matraPos]);
    matraPos++;
  }

  // Check for 0x093E (ॉ) at the end - if the last matra was 0x093E and there's
  // a following consonant, include it.
  if (matraPos > i + 1) {
    int lastMatraIndex = matraPos - 1;
    if (runes[lastMatraIndex] == 0x093E && lastMatraIndex + 1 < runes.length) {
      if (_isConsonant(runes[lastMatraIndex + 1])) {
        sb.writeCharCode(runes[lastMatraIndex + 1]);
        int afterConsonant = lastMatraIndex + 2;
        while (afterConsonant < runes.length && _isDependentVowelSign(runes[afterConsonant])) {
          sb.writeCharCode(runes[afterConsonant]);
          afterConsonant++;
        }
      }
    }
  }

  return sb.toString();
}

/// Return how many runes starting at [startI] were consumed to build [syllable],
/// following the same logic as _buildSyllable. Returns the new i.
int _consumedRuneCount(List<int> runes, int startI, String syllable) {
  // The syllable was built by _buildSyllable from runes starting at startI.
  // We determine the count by replaying the build logic.

  // Minimum: 1 rune (the consonant base).
  int consumed = 1;
  int pos = startI + 1;

  // Check if halanta was included (the key case for conjuncts).
  if (startI + 1 < runes.length && _isHalanta(runes[startI + 1])) {
    // Halanta was included after the consonant.
    consumed = 2; // consonant + halanta

    // Check if there's a conjunct consonant after the halanta.
    if (startI + 2 < runes.length && _isConsonant(runes[startI + 2])) {
      // Conjunct was included.
      consumed = 3; // consonant + halanta + conjunct

      // Add any vowel signs after the conjunct.
      int matraPos = startI + 3;
      while (matraPos < runes.length && _isDependentVowelSign(runes[matraPos])) {
        consumed++;
        matraPos++;
      }
    }
  } else {
    // No halanta: just consonant + any following matras.
    // Additionally, handle the special case of 0x093E (ॉ).
    while (pos < runes.length && _isDependentVowelSign(runes[pos])) {
      consumed++;
      pos++;
    }

    // After consuming matras, check if the last consumed matra was 0x093E and
    // there's a following consonant that should be included with it.
    if (consumed > 1) {
      int lastMatraIndex = startI + consumed - 1;
      if (runes[lastMatraIndex] == 0x093E && lastMatraIndex + 1 < runes.length) {
        // 0x093E was the last matra consumed. Check if the next rune is a consonant.
        if (_isConsonant(runes[lastMatraIndex + 1])) {
          // Include this following consonant with the 0x093E.
          consumed++;
          // Add any vowel signs after that consonant.
          int afterConsonant = lastMatraIndex + 2;
          while (afterConsonant < runes.length && _isDependentVowelSign(runes[afterConsonant])) {
            consumed++;
            afterConsonant++;
          }
        }
      }
    }
  }

  return startI + consumed;
}

/** Whether [rune] is a dependent vowel sign (matra) attached to a preceding consonant. */
bool _isDependentVowelSign(int rune) {
  // Common Devanagari dependent vowel signs:
  // - Range U+093F–U+094C covers most vowel signs (ु, ू, े,ै की मात्रा etc.)
  // - Range U+09F0–U+09F9 covers ौ and ै in some contexts
  // Individual known values for safety:
  //   0x093F = vowel sign u
  //   0x0940 = vowel sign ū
  //   0x0941 = vowel sign e
  //   0x09F1 = vowel sign ai (ौ combined form)
  //   0x09F2 = vowel sign au
  //   0x093E = vowel sign short o
  // But also accept the full range for robustness.
  return (rune >= 0x093F && rune <= 0x094C) ||
      (rune >= 0x09F0 && rune <= 0x09F2) ||
      rune == 0x093E;
}

/** Whether [rune] is a halanta / virama (्). */
bool _isHalanta(int rune) => rune == 0x094D;

/** Whether [rune] is a consonant (ka→ha range in Devanagari). */
bool _isConsonant(int rune) => rune >= 0x0915 && rune <= 0x0939;

/** Whether [rune] is visarga (ः) or anusvāra (ँ). */
bool _isVisargaOrAnusvara(int rune) =>
    rune == 0x0902 || // visarga
    rune == 0x0901; // anusvāra

/** Whether [rune] is an independent Devanāgarī vowel (svara). */
bool _isIndependentVowel(int rune) {
  // Independent vowels in Devanagari: अ(U+0904), आ(U+0906), इ(U+0907),ई(U+0908),
  // उ(U+0914), ऊ(U+0915), ए(U+0905), ऐ(U+090E), ओ(U+0913), औ(U+0911)
  return rune == 0x0904 || // अ
      rune == 0x0906 || // आ
      rune == 0x0907 || // इ
      rune == 0x0908 || // ई
      rune == 0x0914 || // उ
      rune == 0x0915 || // ऊ
      rune == 0x0905 || // ए
      rune == 0x090E || // ऐ
      rune == 0x0913 || // ओ
      rune == 0x0911;   // औ
}

// End of module