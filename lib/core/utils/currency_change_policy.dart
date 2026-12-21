/// AUD-031 — κανόνας για αλλαγή προεπιλεγμένου νομίσματος.
///
/// Καμία μετατροπή ποσών: το `default_currency` επηρεάζει μόνο προεπιλογές
/// (νέος λογαριασμός) και ορισμένες εμφανίσεις. Η αλλαγή απαιτεί
/// επιβεβαίωση ώστε ο χρήστης να μη θεωρήσει ότι τα ποσά μετατράπηκαν.
class CurrencyChangePolicy {
  const CurrencyChangePolicy._();

  /// Επιστρέφει `true` όταν το νόμισμα αλλάζει πραγματικά.
  ///
  /// Κενή/άκυρη τρέχουσα τιμή (π.χ. λείπον `default_currency`) δεν θεωρείται
  /// αλλαγή — το `_selectedCurrency` είναι ήδη η ενεργή επιλογή του χρήστη.
  static bool requiresWarning(String? current, String? selected) {
    final from = _normalize(current);
    final to = _normalize(selected);
    if (from.isEmpty || to.isEmpty) return false;
    return from != to;
  }

  /// Μήνυμα επιβεβαίωσης για τον διάλογο αλλαγής νομίσματος.
  static String warningMessage(String current, String selected) {
    final from = _normalize(current);
    final to = _normalize(selected);
    return 'Αλλάζετε το προεπιλεγμένο νόμισμα από $from σε $to.\n\n'
        'Τα υπάρχοντα ποσά, οι λογαριασμοί και οι συναλλαγές δεν '
        'μετατρέπονται. Αλλάζει μόνο το προεπιλεγμένο νόμισμα για νέους '
        'λογαριασμούς και ορισμένες εμφανίσεις, και θα ισχύσει μετά την '
        'επόμενη σύνδεση.';
  }

  static String _normalize(String? value) =>
      (value ?? '').trim().toUpperCase();
}
