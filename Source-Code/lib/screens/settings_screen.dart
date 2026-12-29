import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/notification_preferences.dart';
import '../providers/app_theme_controller.dart';
import '../providers/habit_provider.dart';
import '../services/auth_service.dart';
import '../services/local_notification_service.dart';
import '../services/notification_settings_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    this.authService,
    this.notificationSettingsService,
    super.key,
  });

  final AuthService? authService;
  final NotificationSettingsService? notificationSettingsService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final NotificationSettingsService _notificationService =
      widget.notificationSettingsService ?? NotificationSettingsService();
  AuthService get _authService => widget.authService ?? AuthService();

  NotificationPreferences? _preferences;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final preferences = await _notificationService.loadPreferences();
      if (mounted) {
        setState(() => _preferences = preferences);
      }
    } on NotificationSettingsException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _savePreferences(NotificationPreferences updated) async {
    final previous = _preferences;
    if (previous == null) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await _notificationService.savePreferences(
        updated,
        previous: previous,
      );
      if (mounted) {
        setState(() => _preferences = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved.')),
        );
      }
    } on NotificationSettingsException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickReminderTime() async {
    final preferences = _preferences;
    if (preferences == null) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: preferences.reminderMinutesSinceMidnight ~/ 60,
        minute: preferences.reminderMinutesSinceMidnight % 60,
      ),
    );
    if (time != null) {
      await _savePreferences(
        NotificationPreferences(
          enabled: preferences.enabled,
          reminderMinutesSinceMidnight: time.hour * 60 + time.minute,
          weekdays: preferences.weekdays,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await LocalNotificationService.instance.cancelReminders();
      await _authService.signOut();
      if (mounted) {
        context.read<HabitProvider>().clearUserData();
        context.go('/login');
      }
    } on FirebaseNotConfiguredException {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Firebase is not configured, so you could not be signed out.',
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = error.code == 'network-request-failed'
              ? 'Check your connection and try signing out again.'
              : 'We could not sign you out. Please try again.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Your reminders could not be cancelled: ${error.message}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _showInformation(
    String title,
    List<String> paragraphs,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: paragraphs
                .map(
                  (paragraph) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(paragraph),
                  ),
                )
                .toList(growable: false),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferences = _preferences;
    final themeController = context.watch<AppThemeController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (_errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (preferences != null) ...[
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Breakfast reminders',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Enable reminders'),
                              subtitle: const Text(
                                'Use your device notifications at the '
                                'selected local time.',
                              ),
                              value: preferences.enabled,
                              onChanged: _isSaving
                                  ? null
                                  : (enabled) => _savePreferences(
                                        NotificationPreferences(
                                          enabled: enabled,
                                          reminderMinutesSinceMidnight: preferences
                                              .reminderMinutesSinceMidnight,
                                          weekdays: preferences.weekdays,
                                        ),
                                      ),
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.schedule_rounded),
                              title: const Text('Reminder time'),
                              subtitle: Text(preferences.reminderTime),
                              trailing:
                                  const Icon(Icons.chevron_right_rounded),
                              onTap: _isSaving ? null : _pickReminderTime,
                            ),
                            Text(
                              'Repeat on',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              children: List.generate(7, (index) {
                                final weekday = index + 1;
                                final selected =
                                    preferences.weekdays.contains(weekday);
                                return FilterChip(
                                  label: Text(_weekdayLabel(weekday)),
                                  selected: selected,
                                  onSelected: _isSaving
                                      ? null
                                      : (value) {
                                          final days = [
                                            ...preferences.weekdays,
                                          ];
                                          if (value) {
                                            days.add(weekday);
                                          } else {
                                            days.remove(weekday);
                                          }
                                          _savePreferences(
                                            NotificationPreferences(
                                              enabled: preferences.enabled,
                                              reminderMinutesSinceMidnight:
                                                  preferences
                                                      .reminderMinutesSinceMidnight,
                                              weekdays: days..sort(),
                                            ),
                                          );
                                        },
                                );
                              }),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'If reminders do not appear, allow notifications '
                              'for Breakfast Habit Streak in Android settings.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Appearance',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          DropdownButtonFormField<ThemeMode>(
                            value: themeController.themeMode,
                            decoration:
                                const InputDecoration(labelText: 'Theme'),
                            items: const [
                              DropdownMenuItem(
                                value: ThemeMode.system,
                                child: Text('Use device setting'),
                              ),
                              DropdownMenuItem(
                                value: ThemeMode.light,
                                child: Text('Light'),
                              ),
                              DropdownMenuItem(
                                value: ThemeMode.dark,
                                child: Text('Dark'),
                              ),
                            ],
                            onChanged: (mode) async {
                              if (mode == null) {
                                return;
                              }
                              try {
                                await themeController.setThemeMode(mode);
                              } on ThemePreferenceException catch (error) {
                                if (mounted) {
                                  setState(() => _errorMessage = error.message);
                                }
                              }
                            },
                          ),
                          if (themeController.errorMessage case final message?)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                message,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.notifications_outlined),
                            title: const Text('Notification history'),
                            trailing:
                                const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push('/notifications'),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.privacy_tip_outlined),
                            title: const Text('Privacy policy'),
                            onTap: () => _showInformation(
                              'Privacy policy',
                              const [
                                'Your account profile, breakfast completion '
                                    'dates, journal text, and optional photos '
                                    'are stored in Firebase under your account.',
                                'The app uses Firebase Authentication, '
                                    'Cloud Firestore, and Cloud Storage to '
                                    'provide sign-in and synchronize your own '
                                    'records. Do not add information you do '
                                    'not want stored.',
                                'You can request permanent account deletion '
                                    'from Profile. The app removes its known '
                                    'Firestore records and Storage files after '
                                    'reauthentication.',
                              ],
                            ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.description_outlined),
                            title: const Text('Terms and conditions'),
                            onTap: () => _showInformation(
                              'Terms and conditions',
                              const [
                                'Breakfast Habit Streak is a personal habit '
                                    'tracking tool. It is provided for general '
                                    'informational purposes and is not medical '
                                    'or nutrition advice.',
                                'You are responsible for protecting your '
                                    'account credentials and for the content '
                                    'you add to your profile and journal.',
                                'Do not use the app for emergency, medical, '
                                    'or other safety-critical decisions.',
                              ],
                            ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.help_outline_rounded),
                            title: const Text('Help'),
                            onTap: () => _showInformation(
                              'Help',
                              const [
                                'Use Home to record today’s breakfast, '
                                    'Calendar to review daily statuses, and '
                                    'History for older completion records.',
                                'Journal entries can include a breakfast '
                                    'name, notes, date, and an optional photo.',
                                'If a sync fails, check your connection and '
                                    'try again. Reminder delivery also depends '
                                    'on your device notification settings.',
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _signOut,
                      icon: const Icon(Icons.logout),
                      label: Text(_isSaving ? 'Signing out...' : 'Sign out'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  String _weekdayLabel(int weekday) =>
      const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][weekday - 1];
}
