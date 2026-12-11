import 'dart:math';

import 'akshyar_splitter.dart';
import 'phonetic_normalizer.dart';

/// Smart quiz answer matcher for Nepali (Devanagari) text.
///
/// Compares user answers against correct answers using syllable-level comparison
/// with phonetic normalization, so minor mātrā (vowel length) slips and other
/// common errors are forgiven. This is ideal for quiz apps, dictionary lookups,
/// and children's learning apps where strict string equality is too harsh.
///
/// Formula: The [similarity] score is based on normalized edit distance (Levenshtein)
/// over syllable lists of the phonetically normalized strings. The [isCorrect]
/// method uses a [threshold] (default 0.8) to determine if a user answer is correct.
///
/// [similarity]: Returns a score between 0.0 and 1.0, where 1.0 means identical.
/// [isCorrect]: Returns true if the similarity score meets or exceeds the threshold.
class FuzzyMatcher {
  /// The default threshold for considering an answer correct.
  static const double defaultThreshold = 0.8;

  /// Calculates the similarity between two strings based on syllable-level comparison.
  ///
  /// The score is computed as follows:
  /// 1. Trim and collapse whitespace from both strings.
  /// 2. Encode each string into syllable lists using split (Akshyar splitter).
  /// 3. Normalize each syllable list phonetically using PhoneticNormalizer.normalize.
  /// 4. Compute the Levenshtein edit distance over the normalized syllable lists.
  /// 5. Convert the edit distance to a similarity score: 1.0 - (editDistance / maxLength).
  ///
  /// A score of 1.0 means the strings are identical at the syllable level.
  /// A score below 0.5 means the strings are very different.
  ///
  /// Example:
  ///   similarity("सगरमाथा", "सगरमाथa ") ≈ 1.0  (trailing space forgiven)
  ///   similarity("फूल", "फुल") >= 0.8           (svara slip forgiven)
  ///   similarity("नेपाल", "पोखरा") < 0.5       (unrelated words)
  static double similarity(String a, String b) {
    // 1. Trim and collapse whitespace
    final aTrimmed = _collapseWhitespace(a);
    final bTrimmed = _collapseWhitespace(b);

    // 2. Split into syllables
    final aSyllables = split(aTrimmed);
    final bSyllables = split(bTrimmed);

    // 3. Normalize phonetically
    final aNormalized = _syllableListNormalize(aSyllables);
    final bNormalized = _syllableListNormalize(bSyllables);

    // 4. Compute Levenshtein edit distance over syllable lists
    final distance = _levenshteinSyllableDistance(aNormalized, bNormalized);

    // 5. Convert to similarity score
    final maxLength = max(aNormalized.length, bNormalized.length);
    if (maxLength == 0) return 1.0; // both empty
    return 1.0 - (distance / maxLength);
  }

  /// Helper: collapse whitespace (trim and collapse runs of whitespace to single space).
  static String _collapseWhitespace(String s) {
    return s.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Helper: normalize a list of syllables phonetically.
  static List<String> _syllableListNormalize(List<String> syllables) {
    return syllables.map((s) => normalize(s)).toList();
  }

  /// Levenshtein edit distance over lists of strings (syllables).
  ///
  /// Computes the minimum number of single-syllable edits (insertions, deletions,
  /// substitutions) needed to transform one list into the other.
  static int _levenshteinSyllableDistance(List<String> a, List<String> b) {
    final n = a.length;
    final m = b.length;

    // Handle edge cases.
    if (n == 0) return m;
    if (m == 0) return n;

    // Use two rows for space efficiency.
    var prev = List<int>.generate(m + 1, (i) => i);
    var curr = List<int>.filled(m + 1, 0);

    for (int i = 1; i <= n; i++) {
      curr[0] = i;
      for (int j = 1; j <= m; j++) {
        final cost = _syllablesEqual(a[i - 1], b[j - 1]) ? 0 : 1;
        curr[j] = [
          prev[j] + 1, // deletion
          curr[j - 1] + 1, // insertion
          prev[j - 1] + cost, // substitution
        ].reduce(min);
      }
      // Swap rows.
      final temp = prev;
      prev = curr;
      curr = temp;
    }

    return prev[m];
  }

  /// Check if two syllables are equal after phonetic normalization.
  static bool _syllablesEqual(String a, String b) {
    return normalize(a) == normalize(b);
  }
}

/// Checks whether [userAnswer] is correct compared to [correctAnswer].
///
/// The comparison uses syllable-level similarity with phonetic normalization,
/// so minor mātrā (vowel length) slips, ह्रस्व/दीर्घ confusion, and similar
/// sounds are forgiven. The [threshold] parameter (default 0.8) determines
/// the cutoff for correctness.
///
/// Example:
///   isCorrect("सगरमाथa ", "सगरमाथा") == true   (trailing space forgiven)
///   isCorrect("फूल", "फुल") == true              (ह्रस्व/दीर्घ slip forgiven)
///   isCorrect("नेपाल", "पोखरा") == false         (unrelated words)
bool isCorrect(String userAnswer, String correctAnswer,
    {double threshold = FuzzyMatcher.defaultThreshold}) {
  final score = FuzzyMatcher.similarity(userAnswer, correctAnswer);
  return score >= threshold;
}

/// Top-level convenience function for [FuzzyMatcher.similarity].
double similarity(String a, String b) => FuzzyMatcher.similarity(a, b);
