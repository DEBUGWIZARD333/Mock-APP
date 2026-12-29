import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/habit_provider.dart';
import '../services/local_notification_service.dart';
import '../services/profile_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/private_storage_image.dart';
import '../widgets/status_message.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({this.profileService, super.key});

  final ProfileService? profileService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileService _profileService =
      widget.profileService ?? ProfileService();
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final profile = await _profileService.loadProfile();
      if (mounted) {
        setState(() => _profile = profile);
      }
    } on ProfileServiceException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _editName() async {
    final controller = TextEditingController(text: _profile?.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await _profileService.updateName(name);
      await _loadProfile();
    } on ProfileServiceException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _changePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (photo == null || !mounted) {
        return;
      }
      setState(() {
        _isSaving = true;
        _errorMessage = null;
      });
      await _profileService.updateProfilePhoto(photo);
      await _loadProfile();
    } on PlatformException {
      if (mounted) {
        setState(
          () => _errorMessage =
              'We could not open your photo library. Check app permissions.',
        );
      }
    } on ProfileServiceException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _clearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all local data?'),
        content: const Text(
          'This permanently removes your breakfast history, journal entries, '
          'photos, reminder settings, and notification history from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete local data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await LocalNotificationService.instance.cancelAll();
      await _profileService.clearLocalData();
      if (!mounted) {
        return;
      }
      context.read<HabitProvider>().clearUserData();
      context.go('/home');
    } on ProfileServiceException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Local notifications could not be cancelled: ${error.message}',
        );
      }
    } on MissingPluginException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Local notifications are unavailable: ${error.message}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final habitProvider = context.watch<HabitProvider>();
    final photoPath = _profile?.photoPath;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: () => context.push('/settings'),
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (_errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.md),
                      if (_profile == null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: _loadProfile,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Try again'),
                          ),
                        ),
                    ],
                    AppCard(
                      child: Column(
                        children: [
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              photoPath == null
                                  ? const CircleAvatar(
                                      radius: 44,
                                      backgroundColor: DesignColors.softGreen,
                                      child: Icon(
                                        Icons.person_outline,
                                        size: 42,
                                      ),
                                    )
                                  : ClipOval(
                                      child: SizedBox(
                                        width: 88,
                                        height: 88,
                                        child: PrivateStorageImage(
                                          key: ValueKey(photoPath),
                                          loadImage: () => _profileService
                                              .loadPhoto(photoPath),
                                          height: 88,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                              IconButton.filled(
                                onPressed: _isSaving ? null : _changePhoto,
                                tooltip: 'Update profile photo',
                                icon: const Icon(Icons.camera_alt_outlined),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _profile?.name.isNotEmpty == true
                                ? _profile!.name
                                : 'Your profile',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (_profile?.email.isNotEmpty == true)
                            Text(
                              _profile!.email,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: DesignColors.mutedInk),
                            ),
                          if (_profile?.joinedAt case final joinedAt?) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Joined ${MaterialLocalizations.of(context).formatMediumDate(joinedAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          TextButton.icon(
                            onPressed: _isSaving ? null : _editName,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit name'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _metricCard(
                            context,
                            'Current streak',
                            '${habitProvider.currentStreak} days',
                            Icons.local_fire_department_outlined,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _metricCard(
                            context,
                            'Longest streak',
                            '${habitProvider.longestStreak} days',
                            Icons.emoji_events_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _metricCard(
                      context,
                      'Completed breakfasts',
                      '${habitProvider.totalCompletedDays}',
                      Icons.check_circle_outline_rounded,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextButton(
                      onPressed: _isSaving ? null : _clearLocalData,
                      child: Text(
                        'Delete all local data',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return AppCard(
      child: Row(
        children: [
          Icon(icon, color: DesignColors.green),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
