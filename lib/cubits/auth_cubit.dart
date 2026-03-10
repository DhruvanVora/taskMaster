import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:injectable/injectable.dart';
import '../services/auth_service.dart';

class AuthState {
  final String? token;
  final String? userId;
  final String? email;
  final DateTime? expiryDate;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.token,
    this.userId,
    this.email,
    this.expiryDate,
    this.isLoading = false,
    this.error,
  });

  bool get isAuthenticated =>
      token != null &&
      expiryDate != null &&
      expiryDate!.isAfter(DateTime.now());

  AuthState copyWith({
    String? token,
    String? userId,
    String? email,
    DateTime? expiryDate,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearAll = false,
  }) {
    if (clearAll) {
      return const AuthState();
    }
    return AuthState(
      token: token ?? this.token,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      expiryDate: expiryDate ?? this.expiryDate,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

@injectable
class AuthCubit extends Cubit<AuthState> {
  final AuthService _authService;
  Timer? _authTimer;

  AuthCubit(this._authService) : super(const AuthState());

  Future<void> signUp(String email, String password) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final responseData = await _authService.signUp(email, password);
      final expiryDate = DateTime.now().add(
        Duration(seconds: int.parse(responseData['expiresIn'])),
      );
      emit(
        state.copyWith(
          token: responseData['idToken'],
          userId: responseData['localId'],
          email: responseData['email'],
          expiryDate: expiryDate,
          isLoading: false,
        ),
      );
      _autoLogout();
      await _saveToPrefs();
    } catch (e) {
      String message = e.toString().replaceAll('Exception: ', '');
      if (message.contains('EMAIL_EXISTS')) {
        message = 'This email is already registered.';
      } else if (message.contains('WEAK_PASSWORD')) {
        message = 'Password is too weak. Use at least 6 characters.';
      } else if (message.contains('INVALID_EMAIL')) {
        message = 'Please enter a valid email address.';
      }
      emit(state.copyWith(isLoading: false, error: message));
      throw Exception(message);
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final responseData = await _authService.signIn(email, password);
      final expiryDate = DateTime.now().add(
        Duration(seconds: int.parse(responseData['expiresIn'])),
      );
      emit(
        state.copyWith(
          token: responseData['idToken'],
          userId: responseData['localId'],
          email: responseData['email'],
          expiryDate: expiryDate,
          isLoading: false,
        ),
      );
      _autoLogout();
      await _saveToPrefs();
    } catch (e) {
      String message = e.toString().replaceAll('Exception: ', '');
      if (message.contains('EMAIL_NOT_FOUND')) {
        message = 'No account found with this email.';
      } else if (message.contains('INVALID_PASSWORD') ||
          message.contains('INVALID_LOGIN_CREDENTIALS')) {
        message = 'Invalid email or password.';
      } else if (message.contains('USER_DISABLED')) {
        message = 'This account has been disabled.';
      }
      emit(state.copyWith(isLoading: false, error: message));
      throw Exception(message);
    }
  }

  Future<void> signInWithGoogle() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final responseData = await _authService.signInWithGoogle();
      final expiryDate = DateTime.now().add(
        Duration(seconds: int.parse(responseData['expiresIn'])),
      );
      emit(
        state.copyWith(
          token: responseData['idToken'],
          userId: responseData['localId'],
          email: responseData['email'],
          expiryDate: expiryDate,
          isLoading: false,
        ),
      );
      _autoLogout();
      await _saveToPrefs();
    } catch (e) {
      String message = e.toString().replaceAll('Exception: ', '');
      emit(state.copyWith(isLoading: false, error: message));
      throw Exception(message);
    }
  }

  Future<bool> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('token')) return false;
    final String? expiryDateString = prefs.getString('expiryDate');
    if (expiryDateString == null) return false;
    final expiryDate = DateTime.parse(expiryDateString);
    if (expiryDate.isBefore(DateTime.now())) return false;
    emit(
      state.copyWith(
        token: prefs.getString('token'),
        userId: prefs.getString('userId'),
        email: prefs.getString('email'),
        expiryDate: expiryDate,
      ),
    );
    _autoLogout();
    return true;
  }

  Future<void> logout() async {
    _authTimer?.cancel();
    _authTimer = null;
    await _authService.googleSignOut();
    emit(state.copyWith(clearAll: true));
    final prefs = await SharedPreferences.getInstance();
    prefs.clear();
  }

  void _autoLogout() {
    _authTimer?.cancel();
    final timeToExpiry = state.expiryDate!.difference(DateTime.now()).inSeconds;
    _authTimer = Timer(Duration(seconds: timeToExpiry), logout);
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('token', state.token!);
    prefs.setString('userId', state.userId!);
    prefs.setString('email', state.email!);
    prefs.setString('expiryDate', state.expiryDate!.toIso8601String());
  }

  @override
  Future<void> close() {
    _authTimer?.cancel();
    return super.close();
  }
}
