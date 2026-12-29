import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/journal_entry.dart';
import '../services/local_data_store.dart';
import '../utilities/calendar_date.dart';

class JournalService {
  static const _entriesKey = 'journalEntries';

  Future<List<JournalEntry>> getEntries({DateTime? date}) async {
    final entries = await _readEntries();
    final selectedDate = date == null ? null : CalendarDate.fromDateTime(date);
    return entries
        .where(
          (entry) =>
              selectedDate == null ||
              CalendarDate.fromDateTime(entry.date) == selectedDate,
        )
        .toList()
      ..sort((left, right) => right.date.compareTo(left.date));
  }

  Future<JournalEntry> saveEntry({
    required DateTime date,
    required String name,
    required String description,
    JournalEntry? existing,
    XFile? photo,
    bool removePhoto = false,
  }) async {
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

    final entries = await _readEntries();
    if (existing != null && !entries.any((entry) => entry.id == existing.id)) {
      throw const JournalServiceException(
        'This journal entry is no longer available on this device.',
      );
    }
    final oldImagePath = existing?.imagePath;
    if (oldImagePath != null && !await _isOwnedImagePath(oldImagePath)) {
      throw const JournalServiceException(
        'This journal entry references a photo outside app storage.',
      );
    }

    var imagePath = removePhoto ? null : oldImagePath;
    String? newImagePath;
    if (photo != null) {
      final file = File(photo.path);
      late final int fileLength;
      try {
        fileLength = await file.length();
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
      final directory = await _imageDirectory();
      final extension = _fileExtension(photo.name);
      newImagePath = '${directory.path}${Platform.pathSeparator}'
          '${DateTime.now().microsecondsSinceEpoch}.$extension';
      try {
        await file.copy(newImagePath);
      } on FileSystemException {
        throw const JournalServiceException(
          'The selected journal photo could not be copied into app storage.',
        );
      }
      imagePath = newImagePath;
    }

    final now = DateTime.now();
    final saved = JournalEntry(
      id: existing?.id ?? now.microsecondsSinceEpoch.toString(),
      userId: 'local',
      date: CalendarDate.fromDateTime(date),
      name: cleanName,
      description: cleanDescription,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      imagePath: imagePath,
    );
    entries.removeWhere((entry) => entry.id == saved.id);
    entries.add(saved);

    try {
      await LocalDataStore.writeList(
        _entriesKey,
        entries.map(_toMap).toList(growable: false),
      );
    } on StateError {
      if (newImagePath != null) {
        await _deleteImage(newImagePath);
      }
      throw const JournalServiceException(
        'Your journal entry could not be saved on this device.',
      );
    }

    if (oldImagePath != null &&
        oldImagePath != imagePath &&
        await _isOwnedImagePath(oldImagePath)) {
      await _deleteImage(oldImagePath);
    }
    return saved;
  }

  Future<void> deleteEntry(JournalEntry entry) async {
    final entries = await _readEntries();
    JournalEntry? existing;
    for (final item in entries) {
      if (item.id == entry.id) {
        existing = item;
        break;
      }
    }
    if (existing == null) {
      throw const JournalServiceException(
        'This journal entry is no longer available on this device.',
      );
    }
    final imagePath = existing.imagePath;
    if (imagePath != null && !await _isOwnedImagePath(imagePath)) {
      throw const JournalServiceException(
        'This journal entry references a photo outside app storage.',
      );
    }

    entries.removeWhere((item) => item.id == entry.id);
    try {
      await LocalDataStore.writeList(
        _entriesKey,
        entries.map(_toMap).toList(growable: false),
      );
    } on StateError {
      throw const JournalServiceException(
        'Your journal entry could not be deleted from this device.',
      );
    }
    if (imagePath != null) {
      await _deleteImage(imagePath);
    }
  }

  Future<Uint8List> loadPhoto(String path) async {
    if (!await _isOwnedImagePath(path)) {
      throw const JournalServiceException(
        'You can only view photos stored by this app.',
      );
    }
    try {
      return await File(path).readAsBytes();
    } on FileSystemException {
      throw const JournalServiceException(
        'The journal photo could not be loaded from this device.',
      );
    }
  }

  Future<List<JournalEntry>> _readEntries() async {
    try {
      return (await LocalDataStore.readList(_entriesKey))
          .map(_fromMap)
          .toList(growable: true);
    } on FormatException {
      throw const JournalServiceException(
        'Saved journal data is damaged and could not be read.',
      );
    }
  }

  Map<String, dynamic> _toMap(JournalEntry entry) => {
        'id': entry.id,
        'userId': entry.userId,
        'date': CalendarDate.key(entry.date),
        'name': entry.name,
        'description': entry.description,
        'createdAt': entry.createdAt?.toIso8601String(),
        'updatedAt': entry.updatedAt?.toIso8601String(),
        'imagePath': entry.imagePath,
      };

  JournalEntry _fromMap(Map<String, dynamic> data) {
    final id = data['id'];
    final date = data['date'];
    final name = data['name'];
    final description = data['description'];
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    final imagePath = data['imagePath'];
    final parsedDate = date is String ? CalendarDate.parseKey(date) : null;
    if (id is! String ||
        parsedDate == null ||
        name is! String ||
        description is! String ||
        (imagePath != null && imagePath is! String)) {
      throw const FormatException('Invalid saved journal entry.');
    }
    return JournalEntry(
      id: id,
      userId: 'local',
      date: parsedDate,
      name: name,
      description: description,
      createdAt: createdAt is String ? DateTime.tryParse(createdAt) : null,
      updatedAt: updatedAt is String ? DateTime.tryParse(updatedAt) : null,
      imagePath: imagePath is String ? imagePath : null,
    );
  }

  Future<Directory> _imageDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documents.path}${Platform.pathSeparator}'
      'breakfast_habit_streak${Platform.pathSeparator}journal',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<bool> _isOwnedImagePath(String path) async {
    final directory = await _imageDirectory();
    final prefix = '${directory.absolute.path}${Platform.pathSeparator}';
    return File(path).absolute.path.startsWith(prefix);
  }

  Future<void> _deleteImage(String path) async {
    if (await _isOwnedImagePath(path)) {
      final file = File(path);
      if (!await file.exists()) {
        return;
      }
      try {
        await file.delete();
      } on FileSystemException {
        throw const JournalServiceException(
          'The journal text was saved, but its photo could not be deleted.',
        );
      }
    }
  }

  String _fileExtension(String name) {
    final extension = name.split('.').last.toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)
        ? extension
        : 'jpg';
  }
}

class JournalServiceException implements Exception {
  const JournalServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
