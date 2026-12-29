import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/breakfast_entry.dart';
import 'firebase_service.dart';

class BreakfastTrackingService {
  BreakfastTrackingService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore;

  final FirebaseAuth? _firebaseAuth;
  final FirebaseFirestore? _firestore;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database =>
      _firestore ?? FirebaseFirestore.instance;

  Future<List<BreakfastEntry>> getCurrentWeekEntries() async {
    final user = _requireCurrentUser();
    final today = _dateOnly(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final entries = _database
        .collection('users')
        .doc(user.uid)
        .collection('breakfastEntries')
        .where('date', isGreaterThanOrEqualTo: _dateKey(weekStart))
        .where('date', isLessThanOrEqualTo: _dateKey(today));

    try {
      final snapshot = await entries.get();
      return snapshot.docs
          .map(
            (document) => _entryFromSnapshot(
              document,
              expectedUserId: user.uid,
            ),
          )
          .toList(growable: false);
    } on FirebaseException catch (error) {
      throw BreakfastTrackingException(_messageFor(error.code));
    }
  }

  Future<BreakfastTrackingResult> markCompletedToday() async {
    final user = _requireCurrentUser();
    final date = _dateOnly(DateTime.now());
    final dateKey = _dateKey(date);
    final reference = _entryDocument(user.uid, dateKey);

    try {
      final created = await _database.runTransaction<bool>((transaction) async {
        final existing = await transaction.get(reference);
        if (existing.exists) {
          return false;
        }

        transaction.set(reference, <String, dynamic>{
          'userId': user.uid,
          'date': dateKey,
          'completedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });

      final snapshot = await reference.get();
      if (!snapshot.exists) {
        throw const BreakfastTrackingException(
          'The breakfast entry was not available after saving. Please try again.',
        );
      }

      return BreakfastTrackingResult(
        entry: _entryFromSnapshot(snapshot, expectedUserId: user.uid),
        created: created,
      );
    } on FirebaseException catch (error) {
      throw BreakfastTrackingException(_messageFor(error.code));
    }
  }

  User _requireCurrentUser() {
    if (!FirebaseService.isInitialized) {
      throw const BreakfastTrackingException(
        'Firebase is not configured. Configure Firebase before tracking breakfast.',
      );
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw const BreakfastTrackingException(
        'Sign in before tracking your breakfast.',
      );
    }

    return user;
  }

  DocumentReference<Map<String, dynamic>> _entryDocument(
    String userId,
    String dateKey,
  ) {
    return _database
        .collection('users')
        .doc(userId)
        .collection('breakfastEntries')
        .doc(dateKey);
  }

  BreakfastEntry _entryFromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot, {
    required String expectedUserId,
  }) {
    final data = snapshot.data();
    final userId = data?['userId'];
    final storedDate = data?['date'];
    final timestamp = data?['completedAt'];
    final date = storedDate is String ? DateTime.tryParse(storedDate) : null;

    if (userId is! String ||
        userId != expectedUserId ||
        date == null ||
        _dateKey(date) != snapshot.id ||
        timestamp is! Timestamp) {
      throw const BreakfastTrackingException(
        'The saved breakfast entry has an invalid format.',
      );
    }

    return BreakfastEntry(
      userId: userId,
      date: date,
      completedAt: timestamp.toDate(),
    );
  }

  String _messageFor(String code) {
    return switch (code) {
      'permission-denied' =>
        'Firestore rules prevented saving or loading your breakfast entry.',
      'unauthenticated' => 'Sign in before tracking your breakfast.',
      'unavailable' =>
        'Breakfast tracking is temporarily unavailable. Check your connection and try again.',
      _ => 'We could not save or load your breakfast entry. Please try again.',
    };
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

class BreakfastTrackingResult {
  const BreakfastTrackingResult({
    required this.entry,
    required this.created,
  });

  final BreakfastEntry entry;
  final bool created;
}

class BreakfastTrackingException implements Exception {
  const BreakfastTrackingException(this.message);

  final String message;

  @override
  String toString() => message;
}
