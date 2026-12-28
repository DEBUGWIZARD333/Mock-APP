import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/onboarding_preferences.dart';
import '../services/auth_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/status_message.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    this.authService,
    this.onboardingPreferences,
    super.key,
  });

  final AuthService? authService;
  final OnboardingPreferences? onboardingPreferences;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isSubmitting = false;
  bool _hasError = false;
  String? _message;

  AuthService get _authService => widget.authService ?? AuthService();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _message = null;
    });

    try {
      await _authService.sendPasswordResetEmail(
        email: _emailController.text,
      );
      _showSuccess();
    } on FirebaseNotConfiguredException {
      _showError(
        'Firebase is not configured. Add the Firebase options before '
        'requesting a password reset.',
      );
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') {
        _showSuccess();
      } else {
        _showError(_authErrorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSuccess() {
    if (!mounted) {
      return;
    }

    setState(() {
      _hasError = false;
      _message =
          'If an account exists for this email, a password reset link has been sent.';
    });
  }

  void _showError(String message) {
    if (!mounted) {
      return;
    }

    setState(() {
      _hasError = true;
      _message = message;
    });
  }

  String _authErrorMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Enter a valid email address.',
      'network-request-failed' =>
        'Could not reach Firebase. Check your connection and try again.',
      'too-many-requests' =>
        'There have been too many attempts. Wait a moment and try again.',
      'operation-not-allowed' =>
        'Password reset is disabled for this Firebase project.',
      _ => 'We could not send a reset link. Please try again.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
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
                    'Forgot your password?',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Enter the email address for your account and we will send '
                    'a password reset link.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: DesignColors.mutedInk,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextFormField(
                    key: const ValueKey('reset-email'),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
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
                  if (_message case final message?) ...[
                    const SizedBox(height: AppSpacing.lg),
                    StatusMessage(message: message, isError: _hasError),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _sendResetEmail,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: DesignColors.white,
                            ),
                          )
                        : const Text('Send reset link'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => context.go(
                              '/login',
                              extra: widget.onboardingPreferences,
                            ),
                    child: const Text('Back to login'),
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
