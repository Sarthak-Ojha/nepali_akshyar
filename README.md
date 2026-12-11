# nepali_akshyar

Nepali (Devanagari) text processing for Dart and Flutter: syllable splitting, phonetic normalization, tolerant search, and quiz answer matching.

## Installation

Add `nepali_akshyar` to your `pubspec.yaml`:

```yaml
dependencies:
  nepali_akshyar: ^0.1.0
```

Or install it via the command line:

```bash
dart pub add nepali_akshyar
```

For Flutter projects:

```bash
flutter pub add nepali_akshyar
```

## Features

- **Akshyar Splitter (`split`)**: Splits Nepali words into true syllables, respecting mātrās (vowel signs), halanta conjuncts (`क्ष`, `त्र`, `ज्ञ`, `स्ते`), anusvāra, and visarga.
- **Phonetic Normalizer (`normalize`)**: Normalizes commonly confused Devanagari characters (e.g., `ई`↔`इ`, `ऊ`↔`उ`, `ू`↔`ु`, `श`/`ष`↔`स`, `व`↔`ब`) for internal comparison and search.
- **Fuzzy Matcher (`similarity`, `isCorrect`)**: Compares user answers against correct answers at the syllable level with phonetic normalization.
- **Nepali Search (`search`)**: Ranks candidate strings by exact, phonetic, and fuzzy match kinds.

## Usage

```dart
import 'package:nepali_akshyar/nepali_akshyar.dart';

void main() {
  // Syllable splitting
  print(split('नेपाल')); // ['ने', 'पा', 'ल']
  print(split('नमस्ते')); // ['न', 'म', 'स्ते']

  // Phonetic normalization
  print(normalize('फूल')); // 'फुल'
  print(normalize('शहर')); // 'सहर'

  // Quiz answer matching
  print(isCorrect('फूल', 'फुल')); // true

  // Tolerant search
  final results = search('सहर', ['शहर', 'पोखरा', 'सहर']);
  for (final r in results) {
    print('${r.text} (${r.matchKind}, ${r.score})');
  }
}
