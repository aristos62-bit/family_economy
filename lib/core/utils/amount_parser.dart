// ============================================================
// FILE: amount_parser.dart
// Path: lib/core/utils/amount_parser.dart
// Ρόλος: ΕΝΑΣ αυστηρός κανόνας για αριθμούς/ποσά (AUD-034/AUD-035/AUD-036).
// - Είσοδος χρήστη: ελληνική γραμματική — κόμμα δεκαδικών, τελεία χιλιάδων.
// - Αποθηκευμένα: machine-first (`1.500` = 1,5)· αλλιώς ελληνική γραμματική.
// - Μη αναγνώσιμη τιμή = null (ποτέ σιωπηλό 0.0).
// Καθαρή λογική — χωρίς Flutter/Firebase, ελέγξιμη με unit tests.
// ============================================================

/// Αποτέλεσμα ανάγνωσης/επικύρωσης ποσού (τριπλή κατάσταση).
sealed class AmountParseResult {
  const AmountParseResult();

  /// Η τιμή μόνο όταν το αποτέλεσμα είναι [AmountValid].
  double? get valueOrNull => this is AmountValid ? (this as AmountValid).value : null;

  bool get isValid => this is AmountValid;
}

/// Έγκυρο ποσό.
final class AmountValid extends AmountParseResult {
  const AmountValid(this.value);

  final double value;
}

/// Κενό πεδίο (δεν είναι σφάλμα όταν το πεδίο δεν είναι υποχρεωτικό).
final class AmountEmpty extends AmountParseResult {
  const AmountEmpty();
}

/// Μη έγκυρο ποσό με αιτία.
final class AmountInvalid extends AmountParseResult {
  const AmountInvalid(this.error);

  final AmountError error;
}

/// Αιτίες απόρριψης — ένα σημείο αλήθειας για τα μηνύματα.
enum AmountError {
  required,
  format,
  tooManyDecimals,
  negative,
  zero,
  belowMinimum,
  aboveMaximum,
}

/// Κανόνες ενός πεδίου ποσού.
class AmountFieldPolicy {
  const AmountFieldPolicy({
    this.required = true,
    this.allowZero = false,
    this.allowNegative = false,
    this.minValue,
    this.maxValue = maxStoredAmount,
    this.maxDecimals = 2,
  });

  /// Το ανώτατο όριο της Firestore (1 δισ. — `firestore.rules`).
  static const double maxStoredAmount = 1000000000.0;

  final bool required;
  final bool allowZero;
  final bool allowNegative;
  final double? minValue;
  final double? maxValue;
  final int maxDecimals;

  /// Ποσό κίνησης/αρχικού υπολοίπου κ.λπ. (υποχρεωτικό, > 0).
  static const AmountFieldPolicy moneyRequired = AmountFieldPolicy(
    minValue: 0.01,
  );

  /// Ποσό προϋπολογισμού: κενό = σκόπιμη αφαίρεση, μηδέν = αφαίρεση.
  static const AmountFieldPolicy budget = AmountFieldPolicy(
    required: false,
    allowZero: true,
    minValue: 0,
  );

  /// Αρχικό υπόλοιπο λογαριασμού: κενό/μηδέν επιτρέπονται.
  static const AmountFieldPolicy initialBalance = AmountFieldPolicy(
    required: false,
    allowZero: true,
    minValue: 0,
  );

  /// Τιμή ανά λίτρο καυσίμου (έως 4 δεκαδικά — AUD-056).
  static const AmountFieldPolicy pricePerLiter = AmountFieldPolicy(
    minValue: 0.001,
    maxDecimals: 4,
  );

  /// Λίτρα καυσίμου (έως 3 δεκαδικά).
  static const AmountFieldPolicy liters = AmountFieldPolicy(
    minValue: 0.001,
    maxDecimals: 3,
  );

  /// Διάσταση/ύψος δεξαμενής σε πόντους (μηδέν επιτρέπεται).
  static const AmountFieldPolicy dimension = AmountFieldPolicy(
    required: false,
    allowZero: true,
    minValue: 0,
    maxValue: 100000,
    maxDecimals: 2,
  );

  /// Ποσοστό στόχου εξοικονόμησης 1–50 (ακέραιο).
  static const AmountFieldPolicy percentage = AmountFieldPolicy(
    minValue: 1,
    maxValue: 50,
    maxDecimals: 0,
  );

  /// Μετατροπέας μονάδων/νομισμάτων: χωρίς όριο 1 δισ. (εξαίρεση).
  static const AmountFieldPolicy converter = AmountFieldPolicy(
    required: false,
    allowZero: true,
    maxValue: null,
    maxDecimals: 10,
  );
}

/// Ανάγνωση εισόδου χρήστη χωρίς έλεγχο ορίων (η γραμματική του πεδίου).
///
/// Κενό → [AmountEmpty]· μη αναγνώσιμο → [AmountInvalid].
AmountParseResult parseAmountInput(String raw, {int maxDecimals = 2}) {
  final text = raw.trim();
  if (text.isEmpty) return const AmountEmpty();

  final parsed = _parseGreek(text, maxDecimals: maxDecimals);
  if (parsed.error != null) return AmountInvalid(parsed.error!);
  return AmountValid(parsed.value!);
}

/// Ανάγνωση + επικύρωση με τους κανόνες [policy].
AmountParseResult validateAmountInput(String raw, AmountFieldPolicy policy) {
  final text = raw.trim();
  if (text.isEmpty) {
    return policy.required
        ? const AmountInvalid(AmountError.required)
        : const AmountEmpty();
  }

  final parsed = _parseGreek(text, maxDecimals: policy.maxDecimals);
  if (parsed.error != null) return AmountInvalid(parsed.error!);

  final value = parsed.value!;
  if (!value.isFinite) return const AmountInvalid(AmountError.format);

  // Το -0,00 είναι μηδέν, όχι αρνητικό.
  final negative = value < 0;
  if (negative && !policy.allowNegative) {
    return const AmountInvalid(AmountError.negative);
  }

  final absValue = value.abs();
  if (absValue == 0 && !policy.allowZero) {
    return const AmountInvalid(AmountError.zero);
  }

  final min = policy.minValue;
  if (min != null && value < min) {
    return const AmountInvalid(AmountError.belowMinimum);
  }

  final max = policy.maxValue;
  if (max != null && value > max) {
    return const AmountInvalid(AmountError.aboveMaximum);
  }

  return AmountValid(value);
}

/// Ανάγνωση **αποθηκευμένης** τιμής (Firestore num ή String).
///
/// Σειρά προτεραιότητας:
/// 1. `num` → άμεση τιμή (αν είναι πεπερασμένη και εντός ορίου).
/// 2. Exact machine string `-?\d+(\.\d+)?` → τελεία = δεκαδικό (`1.500` → 1,5).
/// 3. Ελληνική γραμματική (κόμμα δεκαδικών, τελεία χιλιάδων).
/// 4. Οτιδήποτε άλλο → `null` (ποτέ 0.0).
double? parseStoredAmount(dynamic raw) {
  if (raw is num) {
    final value = raw.toDouble();
    if (!value.isFinite) return null;
    if (value.abs() > AmountFieldPolicy.maxStoredAmount) return null;
    return value;
  }

  if (raw is! String) return null;

  final text = raw.trim();
  if (text.isEmpty) return null;

  double? value;

  // Machine-first: καθαρός δεκαδικός με τελεία, χωρίς κόμμα/ομαδοποίηση.
  if (_machinePattern.hasMatch(text)) {
    value = double.tryParse(text);
  } else {
    final parsed = _parseGreek(text, maxDecimals: 10);
    value = parsed.value;
  }

  if (value == null || !value.isFinite) return null;
  if (value.abs() > AmountFieldPolicy.maxStoredAmount) return null;
  return value;
}

// ============================================================
// INTERNAL
// ============================================================

final RegExp _machinePattern = RegExp(r'^-?\d+(?:\.\d+)?$');

/// AUD-050: χωρίς αρχικά μηδενικά — το ακέραιο μέρος είναι `0` ή αρχίζει
/// από 1–9 (αλλιώς το `0.500` θα διαβαζόταν ως 500).
final RegExp _greekPattern = RegExp(
  r'^(-?)(?:(0|[1-9]\d*)|([1-9]\d{0,2}(?:\.\d{3})+))(?:,(\d+))?$',
);

class _GreekParse {
  const _GreekParse({this.value, this.error});

  final double? value;
  final AmountError? error;
}

_GreekParse _parseGreek(String text, {required int maxDecimals}) {
  final match = _greekPattern.firstMatch(text);
  if (match == null) return const _GreekParse(error: AmountError.format);

  final fraction = match.group(4) ?? '';
  if (fraction.isNotEmpty && fraction.length > maxDecimals) {
    return const _GreekParse(error: AmountError.tooManyDecimals);
  }

  final integer = (match.group(2) ?? match.group(3) ?? '').replaceAll('.', '');
  if (integer.isEmpty) return const _GreekParse(error: AmountError.format);

  final normalized = '${match.group(1) ?? ''}$integer'
      '${fraction.isEmpty ? '' : '.$fraction'}';

  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite) {
    return const _GreekParse(error: AmountError.format);
  }

  return _GreekParse(value: value);
}
