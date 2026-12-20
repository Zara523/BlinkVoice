
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firestore_service.dart';

class AuthException implements Exception {
  final String message;

  AuthException(this.message);

  @override
  String toString() => message;
}

// Handles email, Google, guest access and Firestore profiles.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const String _kGuest = 'bv_guest_mode';
  static const String _kOnboarded = 'bv_onboarding_seen';

  final ValueNotifier<bool> isGuest = ValueNotifier(false);
  final ValueNotifier<bool> onboardingSeen = ValueNotifier(false);

  FirebaseAuth get _auth => FirebaseAuth.instance;

  final FirestoreService _firestore = FirestoreService();

  User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Stream<User?> get authChanges {
    try {
      return _auth.authStateChanges();
    } catch (_) {
      return Stream.value(null);
    }
  }

  String get displayName {
    if (isGuest.value) return 'Guest';

    final user = currentUser;

    if (user == null) return 'Guest';

    final name = user.displayName?.trim() ?? '';

    if (name.isNotEmpty) return name;

    return (user.email ?? 'User').split('@').first;
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    isGuest.value = prefs.getBool(_kGuest) ?? false;
    onboardingSeen.value =
        prefs.getBool(_kOnboarded) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_kOnboarded, true);

    onboardingSeen.value = true;
  }

  Future<bool> hasInternet() async {
    try {
      final result = await Connectivity().checkConnectivity();

      return !result.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  // Save authenticated user's profile in Firestore.
  Future<void> _saveUserToFirestore(User? user) async {
    if (user == null) return;

    try {
      await _firestore.createUserProfile(user);

      debugPrint('User profile saved to Firestore!');
    } catch (e, stackTrace) {
      debugPrint('Firestore profile save failed: $e');
      debugPrint('Firestore stack trace: $stackTrace');
    }
  }

  // Guest access works without Firebase account or internet.
  Future<void> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_kGuest, true);

    isGuest.value = true;
  }

  // Email Login
  Future<void> signInWithEmail(
      String email,
      String password,
      ) {
    return _guard(() async {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await _leaveGuest();

      await _saveUserToFirestore(_auth.currentUser);
    });
  }

  // Email Sign Up
  Future<void> signUpWithEmail(
      String name,
      String email,
      String password,
      ) {
    return _guard(() async {
      final credential =
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await credential.user?.updateDisplayName(name.trim());
      await credential.user?.reload();

      await _leaveGuest();

      await _saveUserToFirestore(_auth.currentUser);
    });
  }

  // Google Sign-in
  // Returns false if user cancels sign-in.
  Future<bool> signInWithGoogle() async {
    try {
      final account = await GoogleSignIn().signIn();

      if (account == null) {
        debugPrint('Google Sign-In cancelled by user.');
        return false;
      }

      final googleAuth = await account.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);

      await _leaveGuest();

      await _saveUserToFirestore(_auth.currentUser);

      debugPrint('Google Sign-In successful!');

      return true;

    } on FirebaseAuthException catch (e) {
      debugPrint('GOOGLE FIREBASE AUTH ERROR: ${e.code}');
      debugPrint('ERROR MESSAGE: ${e.message}');

      throw AuthException(_message(e));

    } catch (e, stackTrace) {
      debugPrint('GOOGLE SIGN IN ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');

      throw AuthException(
        'Google sign-in failed: $e',
      );
    }
  }

  // Password Reset
  Future<void> sendPasswordReset(String email) {
    return _guard(
          () => _auth.sendPasswordResetEmail(
        email: email.trim(),
      ),
    );
  }

  // Sign Out
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    try {
      await _auth.signOut();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_kGuest);

    isGuest.value = false;
  }

  Future<void> _leaveGuest() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_kGuest);

    isGuest.value = false;
  }

  Future<void> _guard(
      Future<void> Function() action,
      ) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    } catch (e) {
      debugPrint('AUTH ERROR: $e');

      throw AuthException(
        'Something went wrong. Please try again.',
      );
    }
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks incorrect.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';

      case 'email-already-in-use':
        return 'An account with this email already exists. Try logging in.';

      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';

      case 'network-request-failed':
        return 'No internet connection. You can continue as guest.';

      case 'too-many-requests':
        return 'Too many attempts. Wait a moment and try again.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase.';

      default:
        return 'Authentication failed (${e.code}).';
    }
  }
}
