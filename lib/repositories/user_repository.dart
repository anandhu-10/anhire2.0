import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/profile_model.dart';

final userRepositoryProvider = Provider(
  (ref) => UserRepository(FirebaseFirestore.instance),
);

class UserRepository {
  final FirebaseFirestore _firestore;

  UserRepository(this._firestore);

  Future<void> createProfile(ProfileModel profile) async {
    final docRef = _firestore.collection('profiles').doc(profile.uid);
    final existingDoc = await docRef.get();

    final mapData = profile.toMap();

    if (profile.resumeCloudinaryUrl == null &&
        existingDoc.exists &&
        existingDoc.data() != null &&
        existingDoc.data()!['resumeCloudinaryUrl'] != null) {
      mapData['resumeCloudinaryUrl'] = existingDoc
          .data()!['resumeCloudinaryUrl'];
    }

    if (profile.resumeScore == null &&
        existingDoc.exists &&
        existingDoc.data() != null &&
        existingDoc.data()!['resumeScore'] != null) {
      mapData['resumeScore'] = existingDoc.data()!['resumeScore'];
    }

    await docRef.set(mapData, SetOptions(merge: true));

    // Only set initial student role/status if the user doc does not already exist;
    // never overwrite an existing role or status from the client.
    final userDocRef = _firestore.collection('users').doc(profile.uid);
    final userDoc = await userDocRef.get();
    if (!userDoc.exists) {
      await userDocRef.set({
        'uid': profile.uid,
        'name': profile.fullName,
        'role': 'student',
        'status': 'active',
        'onboardingCompleted': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await userDocRef.update({
        'name': profile.fullName,
        'onboardingCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<ProfileModel?> getProfile(String uid) async {
    final doc = await _firestore.collection('profiles').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return ProfileModel.fromMap(doc.data()!);
    }
    return null;
  }

  Stream<ProfileModel?> profileStream(String uid) {
    return _firestore.collection('profiles').doc(uid).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return ProfileModel.fromMap(doc.data()!);
      }
      return null;
    });
  }
}
