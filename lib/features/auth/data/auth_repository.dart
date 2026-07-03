import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthRepository {
  final FirebaseAuth _auth;

  AuthRepository({
    required FirebaseAuth auth,
  }) : _auth = auth;

  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  User? get currentUser => _auth.currentUser;

  Future<void> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cleanName = name.trim();
      final cleanEmail = email.trim().toLowerCase();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Account could not be created. Please try again.');
      }

      await user.updateDisplayName(cleanName);
      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw Exception('Account created but verification session was lost.');
      }

      await refreshedUser.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<bool> checkCurrentUserEmailVerified() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        throw Exception('Verification session expired. Please login again.');
      }

      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw Exception('Verification session expired. Please login again.');
      }

      return refreshedUser.emailVerified;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> resendVerificationForCurrentUser() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        throw Exception('Verification session expired. Please login again.');
      }

      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw Exception('Verification session expired. Please login again.');
      }

      if (refreshedUser.emailVerified) {
        throw Exception('Your email is already verified.');
      }

      await refreshedUser.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Login failed. Please try again.');
      }

      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw Exception('Login failed. Please try again.');
      }

      final isPasswordUser = refreshedUser.providerData.any(
        (provider) => provider.providerId == 'password',
      );

      if (isPasswordUser && !refreshedUser.emailVerified) {
        await refreshedUser.sendEmailVerification();
        await _auth.signOut();

        throw Exception(
          'Your email is not verified. We sent a new verification link. Please verify your email before login.',
        );
      }
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      final provider = GoogleAuthProvider();

      provider.setCustomParameters({
        'prompt': 'select_account',
      });

      if (kIsWeb) {
        await _auth.signInWithPopup(provider);
      } else {
        await _auth.signInWithProvider(provider);
      }
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();

      if (cleanEmail.isEmpty) {
        throw Exception('Please enter your email address.');
      }

      await _auth.sendPasswordResetEmail(
        email: cleanEmail,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return;
      }

      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> resetPassword({
    required String email,
  }) async {
    await sendPasswordResetEmail(email: email);
  }

  Future<void> updateDisplayName({
    required String name,
  }) async {
    try {
      final cleanName = name.trim();

      if (cleanName.isEmpty) {
        throw Exception('Please enter your name.');
      }

      if (cleanName.length < 2) {
        throw Exception('Name must be at least 2 characters.');
      }

      final user = _auth.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await user.updateDisplayName(cleanName);
      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> reloadCurrentUser() async {
    try {
      final user = _auth.currentUser;

      if (user == null) return;

      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Logout failed. Please try again.');
    }
  }

  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'popup-closed-by-user':
        return 'Google sign-in was cancelled.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email using another sign-in method.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}