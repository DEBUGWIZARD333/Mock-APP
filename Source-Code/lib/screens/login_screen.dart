import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/onboarding_preferences.dart';
import '../services/auth_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/status_message.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    this.authService,
    this.onboardingPreferences,
    super.key,
  });

  final AuthService? authService;
  final OnboardingPreferences? onboardingPreferences;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _passwordVisible = false;
  bool _isSubmitting = false;
  bool _preferencesSaveFailed = false;
  String? _errorMessage;

  AuthService get _authService => widget.authService ?? AuthService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _preferencesSaveFailed = false;
      _errorMessage = null;
    });

    try {
      await _authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
        onboardingPreferences: widget.onboardingPreferences,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome back.')),
      );
      context.go('/home');
    } on FirebaseNotConfiguredException {
      _showError(
        'Firebase is not configured. Add the Firebase options before logging in.',
      );
    } on FirebaseAuthException catch (error) {
      _showError(_authErrorMessage(error));
    } on UserProfileSaveException catch (error) {
      _showError(_profileErrorMessage(error.code));
      if (mounted) {
        setState(() => _preferencesSaveFailed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String _profileErrorMessage(String code) {
    return switch (code) {
      'permission-denied' =>
        'You are signed in, but Firestore rules prevented saving your '
            'onboarding preferences. Check the user-profile security rules.',
      'unavailable' =>
        'You are signed in, but your preferences could not be saved because '
            'the service is unavailable. Continue to the app and try again later.',
      _ => 'You are signed in, but we could not save your onboarding '
          'preferences. Continue to the app and contact support.',
    };
  }

  void _showError(String message) {
    if (mounted) {
      setState(() => _errorMessage = message);
    }
  }

  String _authErrorMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'Email or password is incorrect. Check your details and try again.',
      'user-disabled' =>
        'This account has been disabled. Contact support for help.',
      'network-request-failed' =>
        'Could not reach Firebase. Check your connection and try again.',
      'too-many-requests' =>
        'There have been too many attempts. Wait a moment and try again.',
      'operation-not-allowed' =>
        'Email and password sign-in is disabled for this Firebase project.',
      _ => 'We could not sign you in. Please try again.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Log in')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Welcome back',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Pick up where your morning routine left off.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: DesignColors.mutedInk,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextFormField(
                    key: const ValueKey('login-email'),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (value) {
                      if (value == null ||
                          !_emailPattern.hasMatch(value.trim())) {
                        return 'Enter a valid email address.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    key: const ValueKey('login-password'),
                    controller: _passwordController,
                    obscureText: !_passwordVisible,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _passwordVisible
                            ? 'Hide password'
                            : 'Show password',
                        onPressed: () {
                          setState(() => _passwordVisible = !_passwordVisible);
                        },
                        icon: Icon(
                          _passwordVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter your password.';
                      }
                      return null;
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => context.push(
                              '/forgot-password',
                              extra: widget.onboardingPreferences,
                            ),
                      child: const Text('Forgot password?'),
                    ),
                  ),
                  if (_errorMessage case final message?) ...[
                    const SizedBox(height: AppSpacing.sm),
                    StatusMessage(message: message, isError: true),
                  ],
                  if (_preferencesSaveFailed) ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('Continue to app'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _signIn,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: DesignColors.white,
                            ),
                          )
                        : const Text('Sign in'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => context.go(
                            '/register',
                            extra: widget.onboardingPreferences,
                          ),
                    child: const Text('Create an account'),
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
