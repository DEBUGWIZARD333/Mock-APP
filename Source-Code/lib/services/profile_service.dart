import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_profile.dart';
import 'firebase_service.dart';

class ProfileService {
  ProfileService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore,
        _storage = storage;

  final FirebaseAuth? _firebaseAuth;
  final FirebaseFirestore? _firestore;
  final FirebaseStorage? _storage;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database =>
      _firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _bucket => _storage ?? FirebaseStorage.instance;

  Future<UserProfile> loadProfile() async {
    final user = _requireCurrentUser();
    try {
      final snapshot = await _database.collection('users').doc(user.uid).get();
      final data = snapshot.data() ?? const <String, dynamic>{};
      final name = data['name'] is String
          ? (data['name'] as String).trim()
          : user.displayName?.trim();
      final joinedAt = data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : user.metadata.creationTime;

      return UserProfile(
        uid: user.uid,
        name: name == null || name.isEmpty ? '' : name,
        email: user.email ?? '',
        joinedAt: joinedAt,
        photoPath:
            data['photoPath'] is String ? data['photoPath'] as String : null,
      );
    } on FirebaseException catch (error) {
      throw ProfileServiceException(_messageFor(error.code));
    }
  }

  Future<void> updateName(String value) async {
    final name = value.trim();
    if (name.isEmpty || name.length > 80) {
      throw const ProfileServiceException(
        'Enter a name between 1 and 80 characters.',
      );
    }

    final user = _requireCurrentUser();
    try {
      await _database.collection('users').doc(user.uid).set(
        {'name': name},
        SetOptions(merge: true),
      );
      await user.updateDisplayName(name);
    } on FirebaseException catch (error) {
      throw ProfileServiceException(_messageFor(error.code));
    }
  }

  Future<String> updateProfilePhoto(XFile photo) async {
    final user = _requireCurrentUser();
    late final int fileLength;
    try {
      fileLength = await File(photo.path).length();
    } on FileSystemException {
      throw const ProfileServiceException(
        'The selected profile photo could not be read.',
      );
    }
    if (fileLength == 0 || fileLength > 5 * 1024 * 1024) {
      throw const ProfileServiceException(
        'Choose a photo smaller than 5 MB.',
      );
    }
    final extension = _fileExtension(photo.name);
    final path =
        'users/${user.uid}/profile/${DateTime.now().microsecondsSinceEpoch}.$extension';
    final reference = _bucket.ref(path);
    var profileSaved = false;

    try {
      final previous =
          await _database.collection('users').doc(user.uid).get();
      final oldPath = previous.data()?['photoPath'];
      if (oldPath is String &&
          oldPath.isNotEmpty &&
          !_isOwnedProfileImagePath(oldPath, user.uid)) {
        throw const ProfileServiceException(
          'Your profile references a photo outside your account.',
        );
      }
      await reference.putFile(
        File(photo.path),
        SettableMetadata(contentType: _contentType(extension)),
      );
      await _database.collection('users').doc(user.uid).set(
        {'photoPath': path},
        SetOptions(merge: true),
      );
      profileSaved = true;
      if (oldPath is String && oldPath.isNotEmpty && oldPath != path) {
        await _bucket.ref(oldPath).delete();
      }
      return path;
    } on FirebaseException catch (error) {
      if (!profileSaved) {
        try {
          await reference.delete();
        } on FirebaseException catch (cleanupError) {
          if (cleanupError.code != 'object-not-found') {
            throw ProfileServiceException(
              '${_messageFor(error.code)} The new photo could not be cleaned '
              'up (${cleanupError.code}).',
            );
          }
        }
      } else {
        throw ProfileServiceException(
          'Your new profile photo was saved, but an older photo could not be '
          'removed (${error.code}).',
        );
      }
      throw ProfileServiceException(_messageFor(error.code));
    }
  }

  Future<Uint8List> loadPhoto(String path) async {
    final user = _requireCurrentUser();
    if (!_isOwnedProfileImagePath(path, user.uid)) {
      throw const ProfileServiceException(
        'You can only view your own profile photo.',
      );
    }
    try {
      final bytes = await _bucket.ref(path).getData(5 * 1024 * 1024);
      if (bytes == null) {
        throw const ProfileServiceException(
          'The profile photo could not be loaded.',
        );
      }
      return bytes;
    } on FirebaseException catch (error) {
      throw ProfileServiceException(_messageFor(error.code));
    }
  }

  bool _isOwnedProfileImagePath(String path, String uid) {
    final prefix = 'users/$uid/profile/';
    return path.startsWith(prefix) &&
        path.substring(prefix.length).isNotEmpty &&
        !path.substring(prefix.length).contains('/');
  }

  Future<void> deleteAccount({required String password}) async {
    final user = _requireCurrentUser();
    final email = user.email;
    if (email == null || email.isEmpty || password.isEmpty) {
      throw const ProfileServiceException(
        'Enter your password to verify this account deletion.',
      );
    }

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
      for (final collectionName in const [
        'breakfastEntries',
        'journalEntries',
        'notificationHistory',
      ]) {
        await _deleteCollection(user.uid, collectionName);
      }
      await _deleteStorageTree(_bucket.ref('users/${user.uid}'));
      await _database.collection('users').doc(user.uid).delete();
      await user.delete();
    } on FirebaseAuthException catch (error) {
      throw ProfileServiceException(_messageFor(error.code));
    } on FirebaseException catch (error) {
      throw ProfileServiceException(_messageFor(error.code));
    }
  }

  Future<void> _deleteCollection(String uid, String name) async {
    final collection = _database
        .collection('users')
        .doc(uid)
        .collection(name);

    while (true) {
      final snapshot = await collection.limit(400).get();
      if (snapshot.docs.isEmpty) {
        return;
      }
      final batch = _database.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
      if (snapshot.docs.length < 400) {
        return;
      }
    }
  }

  Future<void> _deleteStorageTree(Reference directory) async {
    final result = await directory.listAll();
    await Future.wait(result.items.map((item) => item.delete()));
    await Future.wait(
      result.prefixes.map(_deleteStorageTree),
    );
  }

  User _requireCurrentUser() {
    if (!FirebaseService.isInitialized) {
      throw const ProfileServiceException(
        'Firebase is not configured. Configure Firebase to manage your profile.',
      );
    }
    final user = _auth.currentUser;
    if (user == null) {
      throw const ProfileServiceException('Sign in to manage your profile.');
    }
    return user;
  }

  String _fileExtension(String name) {
    final extension = name.split('.').last.toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)
        ? extension
        : 'jpg';
  }

  String _contentType(String extension) => switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };

  String _messageFor(String code) => switch (code) {
        'permission-denied' =>
          'Firebase rules prevented this profile or account operation.',
        'requires-recent-login' =>
          'For security, sign in again before deleting your account.',
        'wrong-password' || 'invalid-credential' =>
          'The password could not be verified.',
        'network-request-failed' || 'unavailable' =>
          'This operation needs a network connection. Try again when online.',
        _ => 'We could not complete this account operation. Please try again.',
      };
}

class ProfileServiceException implements Exception {
  const ProfileServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
