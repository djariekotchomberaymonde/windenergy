import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:windenergy/features/data/services/firebase/models/position_firebase_model.dart';
import 'package:windenergy/features/domain/entities/turbine.dart';

class TurbineFirebaseModel extends Turbine {
  const TurbineFirebaseModel({
    super.id,
    super.customName,
    super.position,
    super.serialNumber,
    super.createdAt,
    super.status,
  });

  factory TurbineFirebaseModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final map = document.data() ?? <String, dynamic>{};
    final createdAt = map['created_at'] ?? map['createdAt'];

    return TurbineFirebaseModel(
      id: (map['turbine_id'] as num?)?.toInt() ?? 0,
      customName:
          map['custom_name'] as String? ?? map['customName'] as String? ?? '',
      position: PositionFirebaseModel.fromMap(map: map),
      serialNumber:
          map['serial_number'] as String? ??
          map['serialNumber'] as String? ??
          '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      status: map['status'] == 'active'
          ? TurbineStatus.active
          : TurbineStatus.inactive,
    );
  }
}
