import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// Handles email, Google and guest (offline) access.
/// Call `await AuthService.instance.init()` in main() before runApp().
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _kGuest = 'bv_guest_mode';
  static const _kOnboarded = 'bv_onboarding_seen';

  final ValueNotifier<bool> isGuest = ValueNotifier(false);
  final ValueNotifier<bool> onboardingSeen = ValueNotifier(false);

  FirebaseAuth get _auth => FirebaseAuth.instance;
  User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null; // Firebase not initialised (e.g. first launch offline)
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
    final u = currentUser;
    if (u == null) return 'Guest';
    if ((u.displayName ?? '').trim().isNotEmpty) return u.displayName!.trim();
    return (u.email ?? 'User').split('@').first;
  }

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    isGuest.value = p.getBool(_kGuest) ?? false;
    onboardingSeen.value = p.getBool(_kOnboarded) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kOnboarded, true);
    onboardingSeen.value = true;
  }

  Future<bool> hasInternet() async {
    final r = await Connectivity().checkConnectivity();
    return !r.contains(ConnectivityResult.none);
  }

  /// Offline-first: no account, no internet needed.
  Future<void> continueAsGuest() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kGuest, true);
    isGuest.value = true;
  }

  Future<void> signInWithEmail(String email, String password) =>
      _guard(() async {
        await _auth.signInWithEmailAndPassword(
            email: email.trim(), password: password);
        await _leaveGuest();
      });

  Future<void> signUpWithEmail(
          String name, String email, String password) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password);
        await cred.user?.updateDisplayName(name.trim());
        await _leaveGuest();
      });

  /// Returns false if the user closed the Google chooser.
  Future<bool> signInWithGoogle() async {
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) return false;
      final g = await account.authentication;
      final cred = GoogleAuthProvider.credential(
          accessToken: g.accessToken, idToken: g.idToken);
      await _auth.signInWithCredential(cred);
      await _leaveGuest();
      return true;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    } catch (_) {
      throw AuthException(
          'Google sign-in failed. Check your internet and try again.');
    }
  }

  Future<void> sendPasswordReset(String email) => _guard(
      () => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    try {
      await _auth.signOut();
    } catch (_) {}
    final p = await SharedPreferences.getInstance();
    await p.remove(_kGuest);
    isGuest.value = false;
  }

  Future<void> _leaveGuest() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kGuest);
    isGuest.value = false;
  }

  Future<void> _guard(Future<void> Function() run) async {
    try {
      await run();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    } catch (_) {
      throw AuthException('Something went wrong. Please try again.');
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
      default:
        return 'Authentication failed (${e.code}).';
    }
  }
}
