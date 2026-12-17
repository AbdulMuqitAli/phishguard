import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student_model.dart';
import '../routes/route_names.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();

  static const String _kIsLoggedIn = 'is_logged_in';
  static const String _kAuthToken = 'auth_id_token';
  static const String _kUserUid = 'auth_user_uid';
  static const String _kUserEmail = 'auth_user_email';
  static const String _kUserName = 'auth_user_name';
  static const String _kProfileImagePath = 'user_profile_image_path';

  final RxBool isLoading = false.obs;
  final Rx<User?> firebaseUser = Rx<User?>(null);
  final Rx<StudentModel?> currentStudent = Rx<StudentModel?>(null);
  final RxString localProfileImagePath = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _loadLocalProfileImage();
    firebaseUser.bindStream(_authService.authStateChanges);
    ever<User?>(firebaseUser, _onAuthStateChanged);
  }

  Future<void> _loadLocalProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    localProfileImagePath.value = prefs.getString(_kProfileImagePath) ?? '';
  }

  Future<void> setLocalProfileImage(String path) async {
    final prefs = await SharedPreferences.getInstance();
    if (path.isEmpty) {
      await prefs.remove(_kProfileImagePath);
    } else {
      await prefs.setString(_kProfileImagePath, path);
    }
    localProfileImagePath.value = path;
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (user != null) {
      await _persistLocalSession(user);
      currentStudent.value = await _authService.fetchStudentProfile(user.uid);
      await FirestoreService.initializeCollections(user.uid);
    } else {
      currentStudent.value = null;
    }
  }

  Future<void> _persistLocalSession(User user) async {
    final prefs = await SharedPreferences.getInstance();
    final token = await user.getIdToken();
    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserUid, user.uid);
    await prefs.setString(_kUserEmail, user.email ?? '');
    await prefs.setString(
      _kUserName,
      currentStudent.value?.fullName ?? user.displayName ?? 'Student',
    );
    if (token != null) {
      await prefs.setString(_kAuthToken, token);
    }
  }

  Future<void> _clearLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kIsLoggedIn);
    await prefs.remove(_kAuthToken);
    await prefs.remove(_kUserUid);
    await prefs.remove(_kUserEmail);
    await prefs.remove(_kUserName);
  }

  Future<bool> hasSavedLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_kIsLoggedIn) ?? false;
    final token = prefs.getString(_kAuthToken);
    return loggedIn && token != null && token.isNotEmpty;
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    if (fullName.trim().isEmpty ||
        email.trim().isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showError('Please fill in Full Name, Email, Password, and Confirm Password.');
      return;
    }
    if (!GetUtils.isEmail(email.trim())) {
      _showError('Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      _showError('Password must be at least 6 characters.');
      return;
    }
    if (password != confirmPassword) {
      _showError('Password and Confirm Password do not match.');
      return;
    }

    try {
      isLoading.value = true;
      await _authService.registerStudent(
        fullName: fullName,
        email: email,
        password: password,
      );

      // Sign out immediately until email is verified so unverified users don't stay logged in
      await _authService.logout();
      await _clearLocalSession();

      Get.snackbar(
        'Registration Successful',
        'Account created and verification email sent. Please verify your email before logging in.',
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.offAllNamed(RouteNames.login);
    } on FirebaseAuthException catch (e) {
      _showError(_mapAuthError(e.code));
    } catch (e) {
      _showError('Registration failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      _showError('Please enter both email and password.');
      return;
    }

    try {
      isLoading.value = true;
      final cred = await _authService.loginStudent(
        email: email,
        password: password,
      );

      final user = cred.user;
      if (user == null) {
        _showError('Unable to retrieve user account.');
        return;
      }

      await user.reload();
      final refreshedUser = _authService.currentUser ?? user;

      if (!refreshedUser.emailVerified) {
        await _authService.logout();
        await _clearLocalSession();
        _showError('Please verify your email address before logging in.');
        return;
      }

      currentStudent.value =
      await _authService.fetchStudentProfile(refreshedUser.uid);

      if (rememberMe) {
        await _persistLocalSession(refreshedUser);
      } else {
        await _clearLocalSession();
      }

      Get.offAllNamed(RouteNames.dashboard);
    } on FirebaseAuthException catch (e) {
      _showError(_mapAuthError(e.code));
    } catch (e) {
      _showError('Login failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> forgotPassword(String email) async {
    if (email.trim().isEmpty || !GetUtils.isEmail(email.trim())) {
      _showError('Please enter a valid registered email address.');
      return;
    }

    try {
      isLoading.value = true;
      await _authService.sendPasswordReset(email);
      Get.snackbar(
        'Reset Email Sent',
        'A password reset link has been sent to ${email.trim()}.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } on FirebaseAuthException catch (e) {
      _showError(_mapAuthError(e.code));
    } catch (e) {
      _showError('Failed to send reset email: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try {
      isLoading.value = true;
      await _authService.logout();
      await _clearLocalSession();
      currentStudent.value = null;
      Get.offAllNamed(RouteNames.login);
    } catch (e) {
      _showError('Logout failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _showError(String message) {
    Get.snackbar(
      'Error',
      message,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Invalid email address format.';
      case 'weak-password':
        return 'Password is too weak (minimum 6 characters).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication error ($code).';
    }
  }
}
