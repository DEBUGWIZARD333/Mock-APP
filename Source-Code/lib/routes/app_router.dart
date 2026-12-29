import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/onboarding_preferences.dart';
import '../screens/destination_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';
import '../services/auth_service.dart';
import '../widgets/main_navigation_scaffold.dart';

GoRouter createAppRouter({AuthService? authService}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final auth = authService ?? AuthService();
  const authenticationRoutes = {
    '/login',
    '/register',
    '/onboarding',
    '/forgot-password',
  };
  const protectedRoutes = {
    '/home',
    '/calendar',
    '/insights',
    '/journal',
    '/profile',
  };

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (authenticationRoutes.contains(location) && auth.hasCurrentUser) {
        return '/home';
      }
      if (protectedRoutes.contains(location) && !auth.hasCurrentUser) {
        return '/onboarding';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => SplashScreen(
          isAuthenticated: auth.isAuthenticated,
        ),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) {
          final preferences = state.extra;
          return LoginScreen(
            authService: auth,
            onboardingPreferences: preferences is OnboardingPreferences
                ? preferences
                : null,
          );
        },
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) {
          final preferences = state.extra;
          return RegisterScreen(
            authService: auth,
            onboardingPreferences: preferences is OnboardingPreferences
                ? preferences
                : null,
          );
        },
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) {
          final preferences = state.extra;
          return ForgotPasswordScreen(
            authService: auth,
            onboardingPreferences: preferences is OnboardingPreferences
                ? preferences
                : null,
          );
        },
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/journal',
        name: 'journal',
        builder: (context, state) => const DestinationScreen(
          title: 'Journal',
          description: 'Your breakfast notes will appear here.',
          icon: Icons.menu_book_outlined,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainNavigationScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => HomeScreen(authService: auth),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                name: 'calendar',
                builder: (context, state) => const DestinationScreen(
                  title: 'Calendar',
                  description: 'Your breakfast history will appear here.',
                  icon: Icons.calendar_month_outlined,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                name: 'insights',
                builder: (context, state) => const DestinationScreen(
                  title: 'Insights',
                  description: 'Your habit insights will appear here.',
                  icon: Icons.insights_outlined,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) => ProfileScreen(authService: auth),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
