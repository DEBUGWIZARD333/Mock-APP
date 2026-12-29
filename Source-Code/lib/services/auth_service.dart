import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/onboarding_preferences.dart';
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

  bool get hasCurrentUser =>
      FirebaseService.isInitialized && _auth.currentUser != null;

  Future<bool> isAuthenticated() async {
    if (!FirebaseService.isInitialized) {
      return false;
    }

    final user = await _auth.authStateChanges().first;
    return user != null;
  }

  Future<String?> loadCurrentUserName() async {
    _requireFirebase();
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }

    final profile = await _database.collection('users').doc(user.uid).get();
    final name = profile.data()?['name'];
    if (name is String && name.trim().isNotEmpty) {
      return name.trim();
    }

    final displayName = user.displayName?.trim();
    return displayName == null || displayName.isEmpty ? null : displayName;
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    OnboardingPreferences? onboardingPreferences,
  }) async {
    _requireFirebase();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Authentication returned no user.');
    }

    final profile = <String, Object?>{
      'uid': user.uid,
      'name': name.trim(),
      'email': email.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'onboardingCompleted': onboardingPreferences != null,
      if (onboardingPreferences != null) ...{
        ...onboardingPreferences.toFirestore(nameOverride: name),
        'onboardingCompletedAt': FieldValue.serverTimestamp(),
      },
    };
    await _saveProfile(user.uid, profile);
  }

  Future<void> signIn({
    required String email,
    required String password,
    OnboardingPreferences? onboardingPreferences,
  }) async {
    _requireFirebase();
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Authentication returned no user.');
    }

    if (onboardingPreferences != null) {
      await _saveProfile(user.uid, {
        'uid': user.uid,
        'email': user.email ?? email.trim(),
        ...onboardingPreferences.toFirestore(),
        'onboardingCompletedAt': FieldValue.serverTimestamp(),
      }, merge: true);
    }
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    _requireFirebase();
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    _requireFirebase();
    await _auth.signOut();
  }

  void _requireFirebase() {
    if (!FirebaseService.isInitialized) {
      throw const FirebaseNotConfiguredException();
    }
  }

  Future<void> _saveProfile(
    String uid,
    Map<String, Object?> profile, {
    bool merge = false,
  }) async {
    try {
      final document = _database.collection('users').doc(uid);
      if (merge) {
        await document.set(profile, SetOptions(merge: true));
      } else {
        await document.set(profile);
      }
    } on FirebaseException catch (error) {
      throw UserProfileSaveException(error.code);
    }
  }
}

class FirebaseNotConfiguredException implements Exception {
  const FirebaseNotConfiguredException();
}

class UserProfileSaveException implements Exception {
  const UserProfileSaveException(this.code);

  final String code;
}
