import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<AppUser?>? _authSub;

  AuthProvider(this._authService) {
    _init();
  }

  void _init() {
    _currentUser = _authService.currentUser;
    _authService.currentUserNotifier.addListener(_onUserNotifierChanged);
    _authSub = _authService.authStateChanges().listen((user) {
      _currentUser = user;
      notifyListeners();
    });
  }

  void _onUserNotifierChanged() {
    final next = _authService.currentUserNotifier.value;
    if (_currentUser?.uid != next?.uid ||
        _currentUser?.fullName != next?.fullName ||
        _currentUser?.profilePictureUrl != next?.profilePictureUrl ||
        _currentUser?.playerLevel != next?.playerLevel ||
        _currentUser?.bio != next?.bio ||
        _currentUser?.specialization != next?.specialization) {
      _currentUser = next;
      notifyListeners();
    }
  }

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isCoach => _currentUser?.role == UserRole.coach;
  bool get isPlayer => _currentUser?.role == UserRole.player;
  bool get isDemoMode => _authService.isUsingDemoUser;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? profilePictureUrl,
    String? specialization,
    String? bio,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.registerWithEmailAndPassword(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
        profilePictureUrl: profilePictureUrl,
        specialization: specialization,
        bio: bio,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendPasswordResetEmail(email);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? fullName,
    String? profilePictureUrl,
    String? specialization,
    String? bio,
    PlayerLevel? playerLevel,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.updateProfile(
        fullName: fullName,
        profilePictureUrl: profilePictureUrl,
        specialization: specialization,
        bio: bio,
        playerLevel: playerLevel,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> loginAsDemoJuan() async {
    await signIn('juan@email.com', 'password123');
  }

  Future<void> loginAsDemoCoach() async {
    await signIn('coach.mark@pickletrack.com', 'password123');
  }

  Future<void> loginAsDemoPlayer() async {
    await signIn('john@pickletrack.com', 'password123');
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _authService.currentUserNotifier.removeListener(_onUserNotifierChanged);
    super.dispose();
  }
}
