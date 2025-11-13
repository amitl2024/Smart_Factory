import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _isLoading = true; // start true until Firebase checks auth
  String? _error;
  User? _user;
  String? _role;

  bool get isLoading => _isLoading;
  String? get error => _error;
  User? get user => _user ?? _auth.currentUser;
  bool get isAuthenticated => _user != null;
  String get userRole => _role ?? 'technician'; // default fallback

  AuthProvider() {
    // 👇 listen for sign in/out automatically
    _auth.authStateChanges().listen((user) async {
      _user = user;
      if (user != null) {
        await loadUserRole();
      } else {
        _role = null;
      }
      _isLoading = false;
      notifyListeners();
    });
  }

  void _setError(String? message) {
    _error = message;
    notifyListeners();
  }

  // Load user role from Firestore
  Future<void> loadUserRole() async {
    try {
      if (_user == null) return;
      final doc = await _db.collection('users').doc(_user!.uid).get();
      _role = doc.exists ? doc['role'] ?? 'technician' : 'technician';
    } catch (e) {
      debugPrint('⚠️ Error loading role: $e');
      _role = 'technician';
    }
    notifyListeners();
  }

  // -------------------- Signup --------------------
  Future<void> signup({
    required String name,
    required String number,
    required String email,
    required String username,
    required String password,
    String role = 'technician',
  }) async {
    _setError(null);
    _isLoading = true;
    notifyListeners();

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _user = cred.user;

      await _db.collection('users').doc(_user!.uid).set({
        'name': name.trim(),
        'number': number.trim(),
        'email': email.trim(),
        'username': username.trim(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _role = role;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // -------------------- Login --------------------
  Future<void> login({required String email, required String password}) async {
    _setError(null);
    _isLoading = true;
    notifyListeners();

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _user = cred.user;
      await loadUserRole();
    } on FirebaseAuthException catch (e) {
      // Common Firebase auth error codes: network-request-failed, wrong-password, user-not-found, etc.
      if (e.code == 'network-request-failed') {
        _setError(
          'Network error: please check your internet connection and try again.',
        );
      } else {
        _setError(e.message ?? e.code);
      }
    } catch (e) {
      final msg = e.toString();
      // Special-case Recaptcha messages which sometimes surface on web/phone verification flows
      if (msg.contains('RecaptchaAction') ||
          msg.toLowerCase().contains('recaptcha')) {
        _setError(
          'reCAPTCHA / network error during sign-in. If you are on web, ensure your Firebase authorized domains and reCAPTCHA keys are configured.',
        );
      } else if (msg.toLowerCase().contains('network')) {
        _setError(
          'Network error during sign-in. Please check your connection and try again.',
        );
      } else {
        _setError(msg);
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // -------------------- Logout --------------------
  Future<void> logout() async {
    await _auth.signOut();
    _user = null;
    _role = null;
    notifyListeners();
  }
}
