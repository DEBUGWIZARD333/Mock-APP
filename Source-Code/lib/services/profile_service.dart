import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/user_profile.dart';
import 'local_data_store.dart';

class ProfileService {
  static const _profileKey = 'localProfile';
  static const _localDataKeys = [
    'breakfastEntries',
    'journalEntries',
    'notificationPreferences',
    'notificationHistory',
    _profileKey,
  ];

  Future<UserProfile> loadProfile() async {
    final data = await _readProfile();
    final joinedAtValue = data['joinedAt'];
    final joinedAt = joinedAtValue is String
        ? DateTime.tryParse(joinedAtValue)
        : null;
    final photoPath = data['photoPath'];
    return UserProfile(
      uid: 'local',
      name: data['name'] is String ? data['name'] as String : '',
      email: '',
      joinedAt: joinedAt ?? DateTime.now(),
      photoPath: photoPath is String ? photoPath : null,
    );
  }

  Future<void> updateName(String value) async {
    final name = value.trim();
    if (name.isEmpty || name.length > 80) {
      throw const ProfileServiceException(
        'Enter a name between 1 and 80 characters.',
      );
    }
    final data = await _readProfile();
    data['name'] = name;
    data.putIfAbsent('joinedAt', () => DateTime.now().toIso8601String());
    await _saveProfile(data);
  }

  Future<String> updateProfilePhoto(XFile photo) async {
    final data = await _readProfile();
    final source = File(photo.path);
    late final int fileLength;
    try {
      fileLength = await source.length();
    } on FileSystemException {
      throw const ProfileServiceException(
        'The selected profile photo could not be read.',
      );
    }
    if (fileLength == 0 || fileLength > 5 * 1024 * 1024) {
      throw const ProfileServiceException('Choose a photo smaller than 5 MB.');
    }

    final directory = await _profileImageDirectory();
    final extension = _fileExtension(photo.name);
    final path =
        '${directory.path}${Platform.pathSeparator}'
        '${DateTime.now().microsecondsSinceEpoch}.$extension';
    try {
      await source.copy(path);
    } on FileSystemException {
      throw const ProfileServiceException(
        'The selected profile photo could not be copied into app storage.',
      );
    }

    final oldPath = data['photoPath'];
    data['photoPath'] = path;
    data.putIfAbsent('joinedAt', () => DateTime.now().toIso8601String());
    try {
      await _saveProfile(data);
    } on ProfileServiceException {
      await _deletePhoto(path);
      rethrow;
    }
    if (oldPath is String && oldPath != path) {
      await _deletePhoto(oldPath);
    }
    return path;
  }

  Future<Uint8List> loadPhoto(String path) async {
    if (!await _isOwnedProfileImagePath(path)) {
      throw const ProfileServiceException(
        'You can only view photos stored by this app.',
      );
    }
    try {
      return await File(path).readAsBytes();
    } on FileSystemException {
      throw const ProfileServiceException(
        'The profile photo could not be loaded from this device.',
      );
    }
  }

  Future<void> clearLocalData() async {
    try {
      final documents = await getApplicationDocumentsDirectory();
      final appData = Directory(
        '${documents.path}${Platform.pathSeparator}breakfast_habit_streak',
      );
      if (await appData.exists()) {
        await appData.delete(recursive: true);
      }
      for (final key in _localDataKeys) {
        await LocalDataStore.remove(key);
      }
    } on FileSystemException {
      throw const ProfileServiceException(
        'App photos could not be removed from this device.',
      );
    } on StateError {
      throw const ProfileServiceException(
        'Saved data could not be removed from this device.',
      );
    } on MissingPluginException {
      throw const ProfileServiceException(
        'Local storage is unavailable on this device.',
      );
    }
  }

  Future<Map<String, dynamic>> _readProfile() async {
    try {
      return await LocalDataStore.readMap(_profileKey);
    } on FormatException {
      throw const ProfileServiceException(
        'Saved profile data is damaged and could not be read.',
      );
    }
  }

  Future<void> _saveProfile(Map<String, dynamic> data) async {
    try {
      await LocalDataStore.writeMap(_profileKey, data);
    } on StateError {
      throw const ProfileServiceException(
        'Your profile could not be saved on this device.',
      );
    }
  }

  Future<Directory> _profileImageDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documents.path}${Platform.pathSeparator}'
      'breakfast_habit_streak${Platform.pathSeparator}profile',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<bool> _isOwnedProfileImagePath(String path) async {
    final directory = await _profileImageDirectory();
    final prefix = '${directory.absolute.path}${Platform.pathSeparator}';
    return File(path).absolute.path.startsWith(prefix);
  }

  Future<void> _deletePhoto(String path) async {
    if (!await _isOwnedProfileImagePath(path)) {
      return;
    }
    final file = File(path);
    if (await file.exists()) {
      try {
        await file.delete();
      } on FileSystemException {
        throw const ProfileServiceException(
          'Your profile was saved, but its older photo could not be deleted.',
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

class ProfileServiceException implements Exception {
  const ProfileServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
