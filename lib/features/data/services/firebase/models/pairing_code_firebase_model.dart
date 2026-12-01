import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:windenergy/features/domain/entities/pairing_code.dart';

class PairingCodeFirebaseModel extends PairingCode {
  const PairingCodeFirebaseModel({
    super.turbineId,
    super.codeHash,
    super.createdAt,
    super.expiresAt,
    super.status,
    super.validatedAt,
  });

  factory PairingCodeFirebaseModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final map = document.data() ?? <String, dynamic>{};

    DateTime? parseDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    return PairingCodeFirebaseModel(
      turbineId: (map['turbine_id'] as num?)?.toInt() ?? 0,
      codeHash: map['code_hash'] as String? ?? map['codeHash'] as String? ?? '',
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      expiresAt: parseDate(map['expires_at'] ?? map['expiresAt']),
      validatedAt: parseDate(map['validated_at'] ?? map['validatedAt']),
      status: map['status'] == 'valid'
          ? PairingStatus.valid
          : PairingStatus.invalid,
    );
  }
}
