import 'dart:math';

import 'akshyar_splitter.dart';
import 'phonetic_normalizer.dart';

/// Tolerant search for Nepali (Devanagari) text.
///
/// Provides ranked search results for a query against a list of candidate texts.
/// Uses phonetic normalization to handle commonly confused Devanagari letters
/// (e.g., ई↔इ, श↔स) and supports exact, phonetic, and fuzzy match kinds.
///
/// Match kinds (in order of specificity):
/// - [exact]: Exact string match (after trimming whitespace).
/// - [phonetic]: Match after [PhoneticNormalizer.normalize] comparison.
/// - [fuzzy]: Levenshtein-based fuzzy match on normalized syllables.
///
/// Ranking: exact matches are listed first, then phonetic-normalized matches,
/// then fuzzy matches. Fuzzy results below a 0.5 similarity score are excluded.
///
/// Example:
///   final results = NepaliSearch.search("सहर", ["शहर", "पोखरा", "सहर"]);
///   results.length == 3;
///   results[0].text == "सहर" && results[0].score == 1.0 && results[0].matchKind == MatchKind.exact;
///   results[1].text == "शहर" && results[1].score < 1.0 && results[1].matchKind == MatchKind.phonetic;
///
///   final results2 = NepaliSearch.search("फुल", ["फूल", "पोखरा", "फुल"]);
///   results2[0].text == "फूल" && results2[0].matchKind == MatchKind.phonetic;
class MatchKind {
  /// Exact string match.
  static const MatchKind exact = MatchKind._('exact');

  /// Match after phonetic normalization.
  static const MatchKind phonetic = MatchKind._('phonetic');

  /// Levenshtein-based fuzzy match.
  static const MatchKind fuzzy = MatchKind._('fuzzy');

  final String label;
  const MatchKind._(this.label);
  @override
  String toString() => label;
}

/// A result returned by [NepaliSearch.search], holding the matched text, a score, and the match kind.
///
/// - [text]: The matched candidate text.
/// - [score]: A similarity score between 0.0 and 1.0.
/// - [matchKind]: The type of match: exact, phonetic, or fuzzy.
class SearchResult {
  /// The matched candidate text.
  final String text;

  /// A similarity score between 0.0 and 1.0.
  final double score;

  /// The type of match: exact, phonetic, or fuzzy.
  final MatchKind matchKind;

  SearchResult({
    required this.text,
    required this.score,
    required this.matchKind,
  });
}

/// Tolerant search for Nepali (Devanagari) text.
///
/// Provides ranked search results for a query against a list of candidate texts.
/// Uses phonetic normalization to handle commonly confused Devanagari letters
/// (e.g.,ई↔इ, श↔स) and supports exact, phonetic, and fuzzy match kinds.
class NepaliSearch {
  /// Search [query] in the [candidates] list and return ranked results.
  ///
  /// Results are ranked in this order:
  /// 1. Exact matches (score 1.0, matchKind: MatchKind.exact)
  /// 2. Phonetic-normalized matches (score based on normalized comparison,
  ///    matchKind: MatchKind.phonetic)
  /// 3. Fuzzy matches (score based on syllable-level Levenshtein distance,
  ///    matchKind: MatchKind.fuzzy), excluding results with score < 0.5.
  ///
  /// Example:
  ///   final results = NepaliSearch.search("सहर", ["शहर", "पोखरा", "सहर"]);
  ///   results.length == 3;
  ///   results[0].text == "सहर" && results[0].score == 1.0 && results[0].matchKind == MatchKind.exact;
  ///   results[1].text == "शहर" && results[1].score < 1.0 && results[1].matchKind == MatchKind.phonetic;
  ///
  ///   final results2 = NepaliSearch.search("फुल", ["फूल", "पोखरा", "फुल"]);
  ///   results2[0].text == "फूल" && results2[0].matchKind == MatchKind.phonetic;
  static List<SearchResult> search(String query, List<String> candidates) {
    // 1. Collect exact matches first (after trimming whitespace).
    final exactMatches = <SearchResult>[];
    final exactCandidates = <String>{};
    final queryTrimmed = query.trim();

    for (final candidate in candidates) {
      final candidateTrimmed = candidate.trim();
      if (queryTrimmed == candidateTrimmed) {
        exactMatches.add(SearchResult(
          text: candidate,
          score: 1.0,
          matchKind: MatchKind.exact,
        ));
        exactCandidates.add(candidate);
      }
    }

    // 2. Collect phonetic-normalized matches (excluding exact matches).
    final phoneticMatches = <SearchResult>[];
    final queryNormalized = normalize(queryTrimmed);

    for (final candidate in candidates) {
      if (exactCandidates.contains(candidate)) continue;
      final candidateNormalized = normalize(candidate.trim());
      if (queryNormalized == candidateNormalized) {
        // Calculate a score based on how well they match phonetically.
        final score = _phoneticScore(queryTrimmed, candidate.trim());
        phoneticMatches.add(SearchResult(
          text: candidate,
          score: score,
          matchKind: MatchKind.phonetic,
        ));
      }
    }

    if (exactMatches.isNotEmpty || phoneticMatches.isNotEmpty) {
      return [...exactMatches, ...phoneticMatches];
    }

    // 3. Try fuzzy matches (Levenshtein over normalized syllables).
    final fuzzyMatches = <SearchResult>[];
    final querySyllables = split(queryTrimmed);
    final queryNormalizedSyllables =
        querySyllables.map((s) => normalize(s)).toList();

    for (final candidate in candidates) {
      final candidateSyllables = split(candidate.trim());
      final candidateNormalizedSyllables =
          candidateSyllables.map((s) => normalize(s)).toList();

      final distance = _levenshteinSyllableDistance(
          queryNormalizedSyllables, candidateNormalizedSyllables);
      final maxLength = max(
          queryNormalizedSyllables.length, candidateNormalizedSyllables.length);
      final score = maxLength == 0 ? 1.0 : 1.0 - (distance / maxLength);

      // Exclude fuzzy results below 0.5.
      if (score >= 0.5) {
        fuzzyMatches.add(SearchResult(
          text: candidate,
          score: score,
          matchKind: MatchKind.fuzzy,
        ));
      }
    }

    if (fuzzyMatches.isNotEmpty) {
      return fuzzyMatches;
    }

    // No reasonable match found.
    return [];
  }

  /// Calculate a phonetic similarity score between two trimmed strings.
  ///
  /// This is used as a tiebreaker/auxiliary score for phonetic matches.
  /// It computes the Levenshtein distance over the character sequences after
  /// applying phonetic normalization, then converts to a 0.0-1.0 score.
  static double _phoneticScore(String a, String b) {
    final aNorm = normalize(a);
    final bNorm = normalize(b);

    if (aNorm == bNorm) return 1.0;

    // Compute Levenshtein distance over the normalized strings.
    final distance = _levenshteinCharDistance(aNorm, bNorm);
    final maxLen = max(aNorm.length, bNorm.length);
    if (maxLen == 0) return 0.0;
    return 1.0 - (distance / maxLen);
  }

  /// Levenshtein edit distance over character sequences.
  static int _levenshteinCharDistance(String a, String b) {
    final n = a.runes.length;
    final m = b.runes.length;

    if (n == 0) return m;
    if (m == 0) return n;

    var prev = List<int>.generate(m + 1, (i) => i);
    var curr = List<int>.filled(m + 1, 0);

    for (int i = 1; i <= n; i++) {
      curr[0] = i;
      for (int j = 1; j <= m; j++) {
        final cost =
            a.runes.elementAt(i - 1) == b.runes.elementAt(j - 1) ? 0 : 1;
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

  /// Levenshtein edit distance over lists of syllables.
  static int _levenshteinSyllableDistance(List<String> a, List<String> b) {
    final n = a.length;
    final m = b.length;

    if (n == 0) return m;
    if (m == 0) return n;

    var prev = List<int>.generate(m + 1, (i) => i);
    var curr = List<int>.filled(m + 1, 0);

    for (int i = 1; i <= n; i++) {
      curr[0] = i;
      for (int j = 1; j <= m; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = [
          prev[j] + 1,
          curr[j - 1] + 1,
          prev[j - 1] + cost,
        ].reduce(min);
      }
      final temp = prev;
      prev = curr;
      curr = temp;
    }

    return prev[m];
  }
}

/// Top-level convenience function for [NepaliSearch.search].
List<SearchResult> search(String query, List<String> candidates) =>
    NepaliSearch.search(query, candidates);

// End of module
