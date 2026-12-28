import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_service.dart';

class AuthService {
  Future<bool> isAuthenticated() async {
    if (!FirebaseService.isInitialized) {
      return false;
    }

    final user = await FirebaseAuth.instance.authStateChanges().first;
    return user != null;
  }
}
