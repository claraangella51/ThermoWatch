import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../core/errors/failures.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;
  StreamSubscription<dynamic>? _authSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  String? _registeredTokenUid;

  AuthCubit({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(AuthInitial()) {
    _listenAuthState();
  }

  void _listenAuthState() {
    _authSubscription = _authRepository.authStateChanges.listen(
      (user) {
        if (user != null) {
          emit(AuthAuthenticated(user));
          // Register FCM token whenever auth state confirms a logged-in user
          _registerFcmToken(user.uid);
        } else {
          emit(AuthUnauthenticated());
        }
      },
      onError: (_) => emit(AuthUnauthenticated()),
    );
  }

  /// Save the device FCM token to Firestore so Cloud Functions
  /// can send push notifications to this device.
  Future<void> _registerFcmToken(String uid) async {
    try {
      if (_registeredTokenUid == uid) return;
      _registeredTokenUid = uid;

      await _tokenRefreshSubscription?.cancel();

      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({'fcmToken': token});
      debugPrint('[Auth] FCM token registered ✓');

      // Listen for token refresh
      _tokenRefreshSubscription =
          FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .update({'fcmToken': newToken});
      });
    } catch (e) {
      debugPrint('[Auth] FCM token registration failed: $e');
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signInWithEmail(email, password);
      emit(AuthAuthenticated(user));
    } on AuthFailure catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Masuk gagal. Silakan coba lagi.'));
    }
  }

  Future<void> register(String email, String password, String name) async {
    emit(AuthLoading());
    try {
      final user =
          await _authRepository.registerWithEmail(email, password, name);
      emit(AuthRegistrationSuccess(user));
      emit(AuthAuthenticated(user));
    } on AuthFailure catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Pendaftaran gagal. Silakan coba lagi.'));
    }
  }

  Future<void> signOut() async {
    try {
      _registeredTokenUid = null;
      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = null;
      await _authRepository.signOut();
      emit(AuthUnauthenticated());
    } catch (_) {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> updateName(String name) async {
    try {
      await _authRepository.updateDisplayName(name);
      final user = await _authRepository.getCurrentUser();
      if (user != null) emit(AuthAuthenticated(user));
    } on AuthFailure catch (e) {
      emit(AuthError(e.message));
    }
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    _tokenRefreshSubscription?.cancel();
    return super.close();
  }
}
