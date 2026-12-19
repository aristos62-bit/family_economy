// ============================================================
// FILE: greek_collation_policy.dart
// Path: lib/core/utils/greek_collation_policy.dart
// Ρόλος: Ενιαία πολιτική ελληνικής αλφαβητικής ταξινόμησης (E125).
// - trim + σύμπτυξη κενών (συμπ. NBSP) + lowercase
// - τελικό ς → σ
// - αφαίρεση τόνων/διαλυτικών (precomposed χάρτης + combining marks)
// - tie-break με raw σύγκριση
// Γνωστό όριο: πολυτονικά (U+1F00–U+1FFF) δεν αποσυντίθενται.
// Καθαρό Dart: χωρίς Flutter/Firebase/intl.
// ============================================================

class GreekCollationPolicy {
  GreekCollationPolicy._();

  static final RegExp _whitespace = RegExp(r'\s+');

  /// Precomposed πεζά με τόνο/διαλυτικά → βασικό γράμμα.
  static const Map<String, String> _folded = {
    'ά': 'α',
    'έ': 'ε',
    'ή': 'η',
    'ί': 'ι',
    'ό': 'ο',
    'ύ': 'υ',
    'ώ': 'ω',
    'ϊ': 'ι',
    'ϋ': 'υ',
    'ΐ': 'ι',
    'ΰ': 'υ',
  };

  /// Κλειδί ταξινόμησης για ελληνική αλφαβητική σειρά.
  static String sortKey(String input) {
    final normalized = input.trim().replaceAll(_whitespace, ' ').toLowerCase();
    final buffer = StringBuffer();
    for (final rune in normalized.runes) {
      // Combining marks (τόνοι/διαλυτικά σε decomposed μορφή).
      if (rune >= 0x0300 && rune <= 0x036F) continue;
      final char = String.fromCharCode(rune);
      if (char == 'ς') {
        buffer.write('σ');
        continue;
      }
      buffer.write(_folded[char] ?? char);
    }
    return buffer.toString();
  }

  /// Σύγκριση με έτοιμα κλειδιά (decorate-sort-undecorate) + raw tie-break.
  static int comparePrepared(
    String keyA,
    String rawA,
    String keyB,
    String rawB,
  ) {
    final byKey = keyA.compareTo(keyB);
    return byKey != 0 ? byKey : rawA.compareTo(rawB);
  }

  /// Σύγκριση δύο κειμένων με ελληνική collation.
  static int compare(String a, String b) =>
      comparePrepared(sortKey(a), a, sortKey(b), b);
}
