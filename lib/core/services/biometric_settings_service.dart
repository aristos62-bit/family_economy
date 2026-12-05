import 'package:cloud_firestore/cloud_firestore.dart';

class BiometricSettings {
  final bool enabled;

  const BiometricSettings({required this.enabled});

  factory BiometricSettings.defaults() => const BiometricSettings(enabled: false);

  BiometricSettings copyWith({bool? enabled}) =>
      BiometricSettings(enabled: enabled ?? this.enabled);
}

class BiometricSettingsService {
  BiometricSettingsService._();
  static final BiometricSettingsService instance = BiometricSettingsService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<BiometricSettings> load(String uid) async {
    final doc = await _userRef(uid).get();
    final data = doc.data();
    if (data == null) return BiometricSettings.defaults();

    // AUD-009: το legacy `biometric_mode` αγνοείται (δεν γράφεται πλέον).
    return BiometricSettings(
      enabled: (data['fingerprint_enabled'] as bool?) ?? false,
    );
  }

  Future<void> setEnabled(String uid, bool enabled) async {
    await _userRef(uid).set(
      {
        'fingerprint_enabled': enabled,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> saveAll(String uid, BiometricSettings s) async {
    await _userRef(uid).set(
      {
        'fingerprint_enabled': s.enabled,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
