import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/breakfast_entry.dart';
import '../utilities/calendar_date.dart';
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

  Future<List<BreakfastEntry>> getAllEntries() async {
    final user = _requireCurrentUser();

    try {
      final snapshot = await _entryCollection(user.uid)
          .orderBy('date')
          .get();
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

  Future<BreakfastEntryPage> getHistoryPage({
    BreakfastEntryCursor? after,
    int pageSize = 20,
  }) async {
    if (pageSize < 1 || pageSize > 100) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be from 1 to 100.');
    }

    final user = _requireCurrentUser();

    try {
      var query = _entryCollection(user.uid)
          .orderBy('date', descending: true)
          .limit(pageSize + 1);
      if (after != null) {
        query = query.startAfterDocument(after._document);
      }

      final snapshot = await query.get();
      final hasMore = snapshot.docs.length > pageSize;
      final documents = snapshot.docs.take(pageSize).toList(growable: false);
      return BreakfastEntryPage(
        entries: documents
            .map(
              (document) => _entryFromSnapshot(
                document,
                expectedUserId: user.uid,
              ),
            )
            .toList(growable: false),
        nextCursor: hasMore && documents.isNotEmpty
            ? BreakfastEntryCursor(documents.last)
            : null,
      );
    } on FirebaseException catch (error) {
      throw BreakfastTrackingException(_messageFor(error.code));
    }
  }

  Future<List<BreakfastEntry>> getCurrentWeekEntries() async {
    final user = _requireCurrentUser();
    final today = _dateOnly(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final entries = _entryCollection(user.uid)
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
    return _entryCollection(userId).doc(dateKey);
  }

  CollectionReference<Map<String, dynamic>> _entryCollection(String userId) {
    return _database
        .collection('users')
        .doc(userId)
        .collection('breakfastEntries');
  }

  BreakfastEntry _entryFromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot, {
    required String expectedUserId,
  }) {
    final data = snapshot.data();
    final userId = data?['userId'];
    final storedDate = data?['date'];
    final timestamp = data?['completedAt'];
    final date = storedDate is String
        ? CalendarDate.parseKey(storedDate)
        : null;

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
      CalendarDate.fromDateTime(date);

  String _dateKey(DateTime date) => CalendarDate.key(date);
}

class BreakfastTrackingResult {
  const BreakfastTrackingResult({
    required this.entry,
    required this.created,
  });

  final BreakfastEntry entry;
  final bool created;
}

class BreakfastEntryCursor {
  const BreakfastEntryCursor(this._document);

  final QueryDocumentSnapshot<Map<String, dynamic>> _document;
}

class BreakfastEntryPage {
  const BreakfastEntryPage({
    required this.entries,
    required this.nextCursor,
  });

  final List<BreakfastEntry> entries;
  final BreakfastEntryCursor? nextCursor;
}

class BreakfastTrackingException implements Exception {
  const BreakfastTrackingException(this.message);

  final String message;

  @override
  String toString() => message;
}
