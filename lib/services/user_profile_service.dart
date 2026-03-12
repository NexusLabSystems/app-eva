import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user_profile.dart';

class UserProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  Stream<AppUserProfile?> watchProfile(String uid) {
    return _doc(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;
      return AppUserProfile.fromMap(snap.id, data);
    });
  }

  Future<void> ensureProfile(User user) async {
    final ref = _doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    await ref.set({
      'email': user.email,
      'role': 'guarnicao',
      'ativo': false,
      'nomeGuerra': null,
      'numeroOrdem': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateDadosBasicos({
    required String uid,
    required String nomeGuerra,
    required String numeroOrdem,
  }) async {
    await _doc(uid).update({
      'nomeGuerra': nomeGuerra.trim(),
      'numeroOrdem': numeroOrdem.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
