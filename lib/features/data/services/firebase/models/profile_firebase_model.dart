import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:windenergy/features/domain/entities/profile.dart';

class ProfileFirebaseModel extends Profile {
  const ProfileFirebaseModel({
    super.id,
    super.email,
    super.fullName,
    super.createdAt,
  });

  factory ProfileFirebaseModel.fromMap({
    required String id,
    required Map<String, dynamic> map,
  }) {
    final createdAt = map['created_at'] ?? map['createdAt'];

    return ProfileFirebaseModel(
      id: id,
      email: map['email'] as String? ?? '',
      fullName: map['full_name'] as String? ?? map['fullName'] as String? ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }
}
