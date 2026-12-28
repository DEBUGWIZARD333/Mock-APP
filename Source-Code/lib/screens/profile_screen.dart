import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    this.authService,
    super.key,
  });

  final AuthService? authService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;
  String? _errorMessage;

  AuthService get _authService => widget.authService ?? AuthService();

  Future<void> _signOut() async {
    setState(() {
      _isSigningOut = true;
      _errorMessage = null;
    });

    try {
      await _authService.signOut();
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have been signed out.')),
      );
      context.go('/login');
    } on FirebaseNotConfiguredException {
      _showError(
        'Firebase is not configured, so your session could not be cleared.',
      );
    } on FirebaseAuthException catch (error) {
      _showError(
        error.code == 'network-request-failed'
            ? 'Could not reach Firebase. Check your connection and try again.'
            : 'We could not sign you out. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      setState(() => _errorMessage = message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_outline, size: 48),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Your profile and preferences will appear here.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  if (_errorMessage case final message?) ...[
                    const SizedBox(height: AppSpacing.lg),
                    StatusMessage(message: message, isError: true),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSigningOut ? null : _signOut,
                      icon: _isSigningOut
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: DesignColors.white,
                              ),
                            )
                          : const Icon(Icons.logout),
                      label: Text(
                        _isSigningOut ? 'Signing out...' : 'Sign out',
                      ),
                    ),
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
