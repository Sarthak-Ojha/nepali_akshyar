import 'package:nepali_akshyar/nepali_akshyar.dart';

/// Example: Using the nepali_akshyar package.
///
/// This is a pure Dart package (no Flutter imports) that handles Nepali
/// (Devanagari) text correctly for quiz apps, dictionaries, news readers,
/// and children's learning apps.
void main() {
  // Feature 1: Akshyar (syllable) splitter
  print('=== Feature 1: Akshyar Syllable Splitter ===');
  print('split("नमस्ते") = ${split('नमस्ते').join(', ')}');
  print('split("नेपाल") = ${split('नेपाल').join(', ')}');
  print('split("सगरमाथा") = ${split('सगरमाथा').join(', ')}');
  print('split("क्षण") = ${split('क्षण').join(', ')}');
  print('split("फूल") = ${split('फूल').join(', ')}');
  print('split("") = ${split('').join(', ')}');
  print('');

  // Feature 2: Phonetic normalizer (for comparison/search only)
  print('=== Feature 2: Phonetic Normalizer ===');
  print('normalize("फूल") = ${normalize('फूल')} (should equal "फुल")');
  print('normalize("शहर") = ${normalize('शहर')} (should equal "सहर")');
  print('normalize("  hello   world  ") = ${normalize('  hello   world  ')}');
  print('');

  // Feature 3: Smart quiz answer matcher
  print('=== Feature 3: Smart Quiz Answer Matcher ===');
  print(
      'similarity("सगरमाथा", "सगरमाथा") = ${similarity('सगरमाथा', 'सगरमाथा')}');
  print(
      'similarity("सगरमाथा ", "सगरमाथa ") = ${similarity('सगरमाथा ', 'सगरमाथa ')}');
  print('isCorrect("सगरमाथा", "सगरमाथा") = ${isCorrect('सगरमाथा', 'सगरमाथा')}');
  print('isCorrect("नेपाल", "पोखरा") = ${isCorrect('नेपाल', 'पोखरा')}');
  print('isCorrect("फूल", "फुल") = ${isCorrect('फूल', 'फुल')}');
  print('');

  // Search demo
  print('=== NepaliSearch Demo ===');
  final searchResults = search('सहर', ['शहर', 'पोखरा', 'सहर']);
  print('search("सहर", ["शहर", "पोखरा", "सहर"]) = ');
  for (final r in searchResults) {
    print(
        '  text=${r.text}, score=${r.score.toStringAsFixed(2)}, kind=${r.matchKind}');
  }
  print('');

  print('All features demonstrated successfully!');
}
