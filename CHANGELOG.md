## 0.1.1

* Fixed dangling library doc comment lint in `nepali_akshyar.dart`.

## 0.1.0

* Implemented Akshyar (syllable) splitter for Nepali (Devanagari) text - respects mātrā, halanta conjuncts, anusvāra/visarga, and independent vowels.
* Implemented Phonetic normalizer for tolerant search/comparison - maps commonly confused Devanagari letters to canonical forms (ई→इ, ऊ→उ, श→स, ष→स, व→ब, chandrabindu→shirbindu).
* Implemented Fuzzy matcher with syllable-level similarity and quiz answer checking - forgives mātrā slips, halanta conjuncts, and minor editing errors.
* Added NepaliSearch with ranked results (exact / phonetic / fuzzy match kinds).
* Public API exports AkshyarSplitter, PhoneticNormalizer, FuzzyMatcher, and NepaliSearch with doc comments.
* Package is pure Dart (no Flutter imports) for use in any Dart project.