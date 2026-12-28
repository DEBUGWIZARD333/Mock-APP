import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_service.dart';

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore;

  final FirebaseAuth? _firebaseAuth;
  final FirebaseFirestore? _firestore;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database =>
      _firestore ?? FirebaseFirestore.instance;

  Future<bool> isAuthenticated() async {
    if (!FirebaseService.isInitialized) {
      return false;
    }

    final user = await _auth.authStateChanges().first;
    return user != null;
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!FirebaseService.isInitialized) {
      throw const FirebaseNotConfiguredException();
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Authentication returned no user.');
    }

    try {
      await _database.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name.trim(),
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw UserProfileCreationException(error.code);
    }
  }
}

class FirebaseNotConfiguredException implements Exception {
  const FirebaseNotConfiguredException();
}

class UserProfileCreationException implements Exception {
  const UserProfileCreationException(this.code);

  final String code;
}
