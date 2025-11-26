import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirestoreService _firestoreService = FirestoreService();

  // Save login state
  Future<void> _saveLoginState(bool isLoggedIn) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', isLoggedIn);
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign up with email and password
  Future<UserCredential?> signUpWithEmail(
    String email,
    String password,
    String name,
  ) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Save login state
      await _saveLoginState(true);

      // Update display name
      await credential.user?.updateDisplayName(name);

      // Save user data to Firestore
      if (credential.user != null) {
        await _firestoreService.saveUser(credential.user!.uid, {
          'name': name,
          'email': email,
          'totalScans': 0,
          'accuracy': 0.0,
          'grade': 'N/A',
        });
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      print('Sign up error: ${e.message}');
      rethrow;
    } catch (e) {
      print('Sign up error: $e');
      rethrow;
    }
  }

  // Sign in with email and password
  Future<UserCredential?> signInWithEmail(
    String email,
    String password,
  ) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      // Save login state
      await _saveLoginState(true);
      
      // Check if user document exists, create if not
      if (credential.user != null) {
        try {
          final userDoc = await _firestoreService.getUser(credential.user!.uid);
          if (!userDoc.exists) {
            // Create user document if it doesn't exist
            await _firestoreService.saveUser(credential.user!.uid, {
              'name': credential.user!.displayName ?? 'User',
              'email': email,
              'totalScans': 0,
              'accuracy': 0.0,
              'grade': 'N/A',
            });
          }
        } catch (e) {
          print('Error checking/creating user document: $e');
          // Don't throw - login should still succeed even if Firestore fails
        }
      }
      
      return credential;
    } on FirebaseAuthException catch (e) {
      print('Sign in error: ${e.message}');
      rethrow;
    } catch (e) {
      print('Sign in error: $e');
      rethrow;
    }
  }

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in
        return null;
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final userCredential = await _auth.signInWithCredential(credential);

      // Save login state
      await _saveLoginState(true);

      // Save user data to Firestore if new user
      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        await _firestoreService.saveUser(userCredential.user!.uid, {
          'name': userCredential.user!.displayName ?? 'User',
          'email': userCredential.user!.email ?? '',
          'photoURL': userCredential.user!.photoURL ?? '',
          'totalScans': 0,
          'accuracy': 0.0,
          'grade': 'N/A',
          'signInMethod': 'google',
        });
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('Google sign in error: ${e.message}');
      throw Exception('Google Sign-In failed. Please use email/password login instead.');
    } catch (e) {
      print('Google sign in error: $e');
      throw Exception('Google Sign-In is not configured. Please use email/password login.');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // Clear login state
      await _saveLoginState(false);
      
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } catch (e) {
      print('Sign out error: $e');
      rethrow;
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      print('Reset password error: ${e.message}');
      rethrow;
    } catch (e) {
      print('Reset password error: $e');
      rethrow;
    }
  }

  // Update user profile
  Future<void> updateProfile({String? displayName, String? photoURL}) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        if (displayName != null) {
          await user.updateDisplayName(displayName);
          await _firestoreService.updateUser(user.uid, {'name': displayName});
        }
        if (photoURL != null) {
          await user.updatePhotoURL(photoURL);
          await _firestoreService.updateUser(user.uid, {'photoURL': photoURL});
        }
      }
    } catch (e) {
      print('Update profile error: $e');
      rethrow;
    }
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Delete user data from Firestore first
        // (You might want to add a cloud function for this)
        await user.delete();
      }
    } catch (e) {
      print('Delete account error: $e');
      rethrow;
    }
  }

  // Get error message
  String getErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'weak-password':
          return 'The password is too weak.';
        case 'email-already-in-use':
          return 'An account already exists with this email.';
        case 'invalid-email':
          return 'The email address is invalid.';
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
          return 'Wrong password provided.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'operation-not-allowed':
          return 'This operation is not allowed.';
        default:
          return error.message ?? 'An error occurred. Please try again.';
      }
    }
    return 'An unexpected error occurred.';
  }
}
