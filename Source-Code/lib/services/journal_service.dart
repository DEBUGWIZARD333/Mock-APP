import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/journal_entry.dart';
import '../utilities/calendar_date.dart';
import 'firebase_service.dart';

class JournalService {
  JournalService({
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

  Future<List<JournalEntry>> getEntries({DateTime? date}) async {
    final user = _requireCurrentUser();

    try {
      Query<Map<String, dynamic>> query = _collection(user.uid);
      if (date != null) {
        query = query.where('date', isEqualTo: CalendarDate.key(date));
      }
      final snapshot = await query.orderBy('date', descending: true).get();
      return snapshot.docs
          .map((document) => _fromData(document.id, document.data(), user.uid))
          .toList(growable: false);
    } on FirebaseException catch (error) {
      throw JournalServiceException(_messageFor(error.code));
    }
  }

  Future<JournalEntry> saveEntry({
    required DateTime date,
    required String name,
    required String description,
    JournalEntry? existing,
    XFile? photo,
    bool removePhoto = false,
  }) async {
    final user = _requireCurrentUser();
    final cleanName = name.trim();
    final cleanDescription = description.trim();
    if (cleanName.isEmpty || cleanName.length > 100) {
      throw const JournalServiceException(
        'Enter a breakfast name between 1 and 100 characters.',
      );
    }
    if (cleanDescription.length > 2000) {
      throw const JournalServiceException(
        'Keep the description to 2,000 characters or fewer.',
      );
    }
    if (existing != null && existing.userId != user.uid) {
      throw const JournalServiceException(
        'You can only edit your own journal entries.',
      );
    }
    final existingImagePath = existing?.imagePath;
    if (existingImagePath != null &&
        !_isOwnedJournalImagePath(existingImagePath, user.uid)) {
      throw const JournalServiceException(
        'This journal entry references a photo outside your account.',
      );
    }
    if (photo != null) {
      late final int fileLength;
      try {
        fileLength = await File(photo.path).length();
      } on FileSystemException {
        throw const JournalServiceException(
          'The selected journal photo could not be read.',
        );
      }
      if (fileLength == 0 || fileLength > 5 * 1024 * 1024) {
        throw const JournalServiceException(
          'Choose a photo smaller than 5 MB.',
        );
      }
    }

    final reference = existing == null
        ? _collection(user.uid).doc()
        : _collection(user.uid).doc(existing.id);
    String? imagePath = removePhoto ? null : existing?.imagePath;
    String? newlyUploadedPath;
    var entrySaved = false;

    try {
      if (photo != null) {
        final extension = _fileExtension(photo.name);
        imagePath =
            'users/${user.uid}/journalImages/${reference.id}-${DateTime.now().microsecondsSinceEpoch}.$extension';
        final imageReference = _bucket.ref(imagePath);
        await imageReference.putFile(
          File(photo.path),
          SettableMetadata(contentType: _contentType(extension)),
        );
        newlyUploadedPath = imagePath;
      }

      await reference.set({
        'userId': user.uid,
        'date': CalendarDate.key(date),
        'name': cleanName,
        'description': cleanDescription,
        'imagePath': imagePath,
        if (existing == null) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      entrySaved = true;

      final snapshot = await reference.get();
      final savedData = snapshot.data();
      if (savedData == null) {
        throw const JournalServiceException(
          'The journal entry was saved but could not be reloaded.',
        );
      }
      final saved = _fromData(reference.id, savedData, user.uid);
      final oldPath = existing?.imagePath;
      if ((newlyUploadedPath != null || removePhoto) &&
          oldPath != null &&
          oldPath.isNotEmpty &&
          oldPath != newlyUploadedPath) {
        await _bucket.ref(oldPath).delete();
      }
      return saved;
    } on FirebaseException catch (error) {
      if (newlyUploadedPath != null && !entrySaved) {
        try {
          await _bucket.ref(newlyUploadedPath).delete();
        } on FirebaseException catch (cleanupError) {
          throw JournalServiceException(
            '${_messageFor(error.code)} The new photo could not be cleaned up '
            '(${cleanupError.code}).',
          );
        }
      }
      if (entrySaved) {
        throw JournalServiceException(
          'Your journal entry was saved, but its final confirmation failed '
          '(${error.code}). Refresh the journal to verify it.',
        );
      }
      throw JournalServiceException(_messageFor(error.code));
    }
  }

  Future<void> deleteEntry(JournalEntry entry) async {
    final user = _requireCurrentUser();
    if (entry.userId != user.uid) {
      throw const JournalServiceException(
        'You can only delete your own journal entries.',
      );
    }
    final imagePath = entry.imagePath;
    if (imagePath != null &&
        !_isOwnedJournalImagePath(imagePath, user.uid)) {
      throw const JournalServiceException(
        'This journal entry references a photo outside your account.',
      );
    }

    try {
      await _collection(user.uid).doc(entry.id).delete();
      if (imagePath != null && imagePath.isNotEmpty) {
        await _bucket.ref(imagePath).delete();
      }
    } on FirebaseException catch (error) {
      throw JournalServiceException(_messageFor(error.code));
    }
  }

  Future<Uint8List> loadPhoto(String path) async {
    final user = _requireCurrentUser();
    if (!_isOwnedJournalImagePath(path, user.uid)) {
      throw const JournalServiceException(
        'You can only view photos from your own journal.',
      );
    }
    try {
      final bytes = await _bucket.ref(path).getData(5 * 1024 * 1024);
      if (bytes == null) {
        throw const JournalServiceException(
          'The journal photo could not be loaded.',
        );
      }
      return bytes;
    } on FirebaseException catch (error) {
      throw JournalServiceException(_messageFor(error.code));
    }
  }

  bool _isOwnedJournalImagePath(String path, String uid) {
    final prefix = 'users/$uid/journalImages/';
    return path.startsWith(prefix) &&
        path.substring(prefix.length).isNotEmpty &&
        !path.substring(prefix.length).contains('/');
  }

  JournalEntry _fromData(
    String id,
    Map<String, dynamic> data,
    String expectedUserId,
  ) {
    final userId = data['userId'];
    final dateKey = data['date'];
    final name = data['name'];
    final description = data['description'];
    final date = dateKey is String ? CalendarDate.parseKey(dateKey) : null;
    final imagePath = data['imagePath'];
    if (userId != expectedUserId ||
        date == null ||
        name is! String ||
        description is! String ||
        (imagePath is String &&
            !_isOwnedJournalImagePath(imagePath, expectedUserId))) {
      throw const JournalServiceException(
        'A saved journal entry has an invalid format.',
      );
    }

    DateTime? timestamp(Object? value) =>
        value is Timestamp ? value.toDate() : null;
    return JournalEntry(
      id: id,
      userId: userId as String,
      date: date,
      name: name,
      description: description,
      createdAt: timestamp(data['createdAt']),
      updatedAt: timestamp(data['updatedAt']),
      imagePath: imagePath is String ? imagePath : null,
    );
  }

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _database.collection('users').doc(uid).collection('journalEntries');

  User _requireCurrentUser() {
    if (!FirebaseService.isInitialized) {
      throw const JournalServiceException(
        'Firebase is not configured. Configure Firebase to use your journal.',
      );
    }
    final user = _auth.currentUser;
    if (user == null) {
      throw const JournalServiceException('Sign in to use your journal.');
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
          'Firebase rules prevented this journal operation.',
        'unavailable' || 'network-request-failed' =>
          'Your journal needs a network connection. Try again when online.',
        _ => 'We could not update your journal. Please try again.',
      };
}

class JournalServiceException implements Exception {
  const JournalServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
