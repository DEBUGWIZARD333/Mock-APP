import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../utilities/design_tokens.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: DesignColors.softGreen,
                    child: Icon(
                      Icons.wb_sunny_rounded,
                      color: DesignColors.green,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Breakfast Habit Streak',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Build a brighter morning, one breakfast at a time.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: DesignColors.mutedInk,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => context.go('/onboarding'),
                      child: const Text('Get started'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('I already have an account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
