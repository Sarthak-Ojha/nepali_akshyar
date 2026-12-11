import 'package:nepali_akshyar/nepali_akshyar.dart';
import 'package:test/test.dart';

void main() {
  group('AkshyarSplitter (split)', () {
    test('splits basic Nepali words into syllables', () {
      expect(split('नेपाल'), ['ने', 'पा', 'ल']);
      expect(split('सगरमाथा'), ['स', 'ग', 'र', 'मा', 'था']);
      expect(split('फूल'), ['फू', 'ल']);
    });

    test('handles halanta conjuncts', () {
      expect(split('नमस्ते'), ['न', 'म', 'स्ते']);
      expect(split('क्षण'), ['क्ष', 'ण']);
    });

    test('handles empty string', () {
      expect(split(''), isEmpty);
    });
  });

  group('PhoneticNormalizer (normalize)', () {
    test('normalizes dirgha u-matra and sibilants', () {
      expect(normalize('फूल'), 'फुल');
      expect(normalize('शहर'), 'सहर');
      expect(normalize('  hello   world  '), 'hello world');
    });
  });

  group('FuzzyMatcher (similarity & isCorrect)', () {
    test('returns 1.0 for identical strings', () {
      expect(similarity('सगरमाथा', 'सगरमाथा'), 1.0);
    });

    test('forgives dirgha/hrasva vowel slips', () {
      expect(isCorrect('फूल', 'फुल'), isTrue);
      expect(isCorrect('नेपाल', 'पोखरा'), isFalse);
    });
  });

  group('NepaliSearch (search)', () {
    test('returns exact and phonetic matches', () {
      final results = search('सहर', ['शहर', 'पोखरा', 'सहर']);
      expect(results.length, 2);
      expect(results[0].text, 'सहर');
      expect(results[0].matchKind, MatchKind.exact);
      expect(results[1].text, 'शहर');
      expect(results[1].matchKind, MatchKind.phonetic);
    });
  });
}
