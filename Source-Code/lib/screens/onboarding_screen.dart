import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/onboarding_preferences.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  int _step = 0;
  TimeOfDay? _reminderTime;
  int? _weeklyGoal;
  bool _goalSkipped = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _continue() {
    if (_step == 0 && !_nameFormKey.currentState!.validate()) {
      return;
    }

    setState(() => _step++);
  }

  void _skipStep() {
    setState(() {
      if (_step == 1) {
        _reminderTime = null;
        _step = 2;
      } else if (_step == 2) {
        _weeklyGoal = null;
        _goalSkipped = true;
      }
    });
  }

  void _goBack() {
    if (_step > 0) {
      setState(() => _step--);
    }
  }

  Future<void> _pickReminderTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 7, minute: 30),
    );
    if (time != null && mounted) {
      setState(() {
        _reminderTime = time;
      });
    }
  }

  void _continueToAuthentication({required bool createAccount}) {
    final reminder = _reminderTime;
    final preferences = OnboardingPreferences(
      name: _nameController.text.trim(),
      reminderMinutesSinceMidnight:
          reminder == null ? null : reminder.hour * 60 + reminder.minute,
      weeklyBreakfastGoal: _weeklyGoal,
    );

    context.go(
      createAccount ? '/register' : '/login',
      extra: preferences,
    );
  }

  Widget _buildStep(BuildContext context) {
    final theme = Theme.of(context);

    return switch (_step) {
      0 => Form(
          key: _nameFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'What should we call you?',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'We\'ll use your name to personalize your breakfast journey.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: DesignColors.mutedInk,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                key: const ValueKey('onboarding-name'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Your name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter your name to continue.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      1 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'When do you usually eat breakfast?',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Choose a local time for your daily reminder. You can skip this '
              'and set it later.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: DesignColors.mutedInk,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: _pickReminderTime,
              icon: const Icon(Icons.alarm_outlined),
              label: Text(
                _reminderTime?.format(context) ?? 'Choose a reminder time',
              ),
            ),
          ],
        ),
      _ => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Set a weekly breakfast goal',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'How many breakfasts would you like to have each week?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: DesignColors.mutedInk,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: List.generate(7, (index) {
                final days = index + 1;
                return ChoiceChip(
                  label: Text('$days ${days == 1 ? 'day' : 'days'}'),
                  selected: _weeklyGoal == days,
                  onSelected: (_) {
                    setState(() {
                      _weeklyGoal = days;
                      _goalSkipped = false;
                    });
                  },
                );
              }),
            ),
            if (_goalSkipped) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'No weekly goal selected. You can set one later.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Your morning, your way')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'STEP ${_step + 1} OF 3',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: DesignColors.green,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 3,
                    minHeight: 6,
                    backgroundColor: DesignColors.softGreen,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _buildStep(context),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_step < 2) ...[
                  Row(
                    children: [
                      if (_step > 0)
                        TextButton(
                          onPressed: _goBack,
                          child: const Text('Back'),
                        ),
                      const Spacer(),
                      FilledButton(
                        onPressed: _continue,
                        child: const Text('Continue'),
                      ),
                    ],
                  ),
                  if (_step == 1)
                    TextButton(
                      onPressed: _skipStep,
                      child: const Text('Skip this step'),
                    ),
                ] else ...[
                  TextButton(
                    onPressed: _goBack,
                    child: const Text('Back'),
                  ),
                  TextButton(
                    onPressed: _goalSkipped
                        ? null
                        : () {
                            setState(() {
                              _weeklyGoal = null;
                              _goalSkipped = true;
                            });
                          },
                    child: Text(
                      _goalSkipped ? 'Goal skipped' : 'Skip this step',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton(
                    onPressed: () =>
                        _continueToAuthentication(createAccount: true),
                    child: const Text('Create an account'),
                  ),
                  TextButton(
                    onPressed: () =>
                        _continueToAuthentication(createAccount: false),
                    child: const Text('I already have an account'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
