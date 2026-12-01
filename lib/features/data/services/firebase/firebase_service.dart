import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:windenergy/features/data/services/db_service.dart';
import 'package:windenergy/features/data/services/firebase/models/pairing_code_firebase_model.dart';
import 'package:windenergy/features/data/services/firebase/models/profile_firebase_model.dart';
import 'package:windenergy/features/data/services/firebase/models/turbine_firebase_model.dart';
import 'package:windenergy/features/domain/entities/pairing_code.dart';
import 'package:windenergy/features/domain/entities/position.dart';
import 'package:windenergy/features/domain/entities/profile.dart';
import 'package:windenergy/features/domain/entities/turbine.dart';
import 'package:windenergy/utils/exceptions.dart';
import 'package:windenergy/utils/result.dart';

class FirebaseService extends DbService {
  FirebaseService({
    required FirebaseFirestore firestore,
    required auth.FirebaseAuth firebaseAuth,
  }) : _firestore = firestore,
       _firebaseAuth = firebaseAuth;

  final FirebaseFirestore _firestore;
  final auth.FirebaseAuth _firebaseAuth;

  ServerException _serverException(Object error) {
    if (error is auth.FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return ServerException(reason: 'invalid credentials');
        case 'email-already-in-use':
          return ServerException(
            reason: 'email address already exists in the system',
          );
        default:
          return ServerException(
            reason: error.message ?? 'authentication failed',
          );
      }
    }
    return ServerException(reason: 'an error occurred on the server');
  }

  @override
  FutureResult<int> createTurbine({
    String userId = '',
    String serialNumber = '',
    String customName = '',
    Position position = const Position(),
  }) async {
    try {
      final turbineId = DateTime.now().millisecondsSinceEpoch;
      await _firestore.collection('turbines').add({
        'turbine_id': turbineId,
        'serial_number': serialNumber,
        'profile_id': userId,
        'custom_name': customName,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'status': 'inactive',
        'created_at': FieldValue.serverTimestamp(),
      });
      return Success<int>(value: turbineId);
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<dynamic> deleteTurbine({int turbineId = 0}) async {
    try {
      final snapshot = await _firestore
          .collection('turbines')
          .where('turbine_id', isEqualTo: turbineId)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.delete();
      }
      return Success();
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<int> readCount({String userId = ''}) async {
    try {
      final snapshot = await _firestore
          .collection('turbines')
          .where('profile_id', isEqualTo: userId)
          .get();
      return Success<int>(value: snapshot.docs.length);
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<PairingCode> readPairingCode({int turbineId = 0}) async {
    try {
      final snapshot = await _firestore
          .collection('pairing_codes')
          .where('turbine_id', isEqualTo: turbineId)
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) {
        return Success<PairingCode>(value: const PairingCode());
      }
      return Success<PairingCode>(
        value: PairingCodeFirebaseModel.fromDocument(snapshot.docs.first),
      );
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<Profile> readProfile({String userId = ''}) async {
    try {
      final document = await _firestore
          .collection('profiles')
          .doc(userId)
          .get();
      if (!document.exists) {
        return Success<Profile>(value: const Profile(id: ''));
      }
      return Success<Profile>(
        value: ProfileFirebaseModel.fromMap(
          id: document.id,
          map: document.data() ?? {},
        ),
      );
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<double> readTotalPowerW({String userId = ''}) async {
    try {
      final snapshot = await _firestore
          .collection('telemetries_hourly')
          .where('profile_id', isEqualTo: userId)
          .get();
      var total = 0.0;
      for (final document in snapshot.docs) {
        total += (document.data()['power_w'] as num?)?.toDouble() ?? 0;
      }
      return Success<double>(value: total);
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<dynamic> readTurbineActivation() async {
    return Success();
  }

  @override
  FutureResult<List<Turbine>> readTurbines({String userId = ''}) async {
    try {
      final snapshot = await _firestore
          .collection('turbines')
          .where('profile_id', isEqualTo: userId)
          .get();
      return Success<List<Turbine>>(
        value: snapshot.docs
            .map(TurbineFirebaseModel.fromDocument)
            .toList(growable: false),
      );
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<String> signIn({String email = '', String password = ''}) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return Success<String>(value: credential.user?.uid ?? '');
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<dynamic> signOut() async {
    try {
      await _firebaseAuth.signOut();
      return Success();
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<String> signUp({
    String fullName = '',
    String email = '',
    String password = '',
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw auth.FirebaseAuthException(code: 'unknown');
      }

      await user.updateDisplayName(fullName);
      await _firestore.collection('profiles').doc(user.uid).set({
        'id': user.uid,
        'email': email,
        'full_name': fullName,
        'created_at': FieldValue.serverTimestamp(),
      });

      return Success<String>(value: user.uid);
    } catch (error) {
      throw _serverException(error);
    }
  }

  @override
  FutureResult<dynamic> updateTurbine({
    int turbineId = 0,
    String customName = '',
    Position position = const Position(),
  }) async {
    try {
      final snapshot = await _firestore
          .collection('turbines')
          .where('turbine_id', isEqualTo: turbineId)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.update({
          'custom_name': customName,
          'latitude': position.latitude,
          'longitude': position.longitude,
        });
      }
      return Success();
    } catch (error) {
      throw _serverException(error);
    }
  }
}
