// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/token_store.dart';
import 'local_unlock_service.dart';

enum AuthState { loading, unauthenticated, authenticated }

class AuthController extends ChangeNotifier {
  AuthController({
    required ApiClient apiClient,
    required TokenStore tokenStore,
    required LocalUnlockService unlockService,
    DateTime Function()? now,
  }) : _apiClient = apiClient,
       _tokenStore = tokenStore,
       _unlockService = unlockService,
       _now = now ?? DateTime.now;

  static const lockAfter = Duration(seconds: 30);

  final ApiClient _apiClient;
  final TokenStore _tokenStore;
  final LocalUnlockService _unlockService;
  final DateTime Function() _now;

  AuthState state = AuthState.loading;
  ApiUser? user;
  bool locked = false;
  bool busy = false;
  String? error;
  DateTime? _backgroundedAt;

  bool get isAuthenticated => state == AuthState.authenticated && user != null;
  bool get hasSession => state == AuthState.authenticated;
  ApiClient get apiClient => _apiClient;

  Future<void> restore() async {
    final tokens = await _tokenStore.read();
    if (tokens == null) {
      state = AuthState.unauthenticated;
      locked = false;
      notifyListeners();
      return;
    }
    locked = true;
    state = AuthState.authenticated;
    notifyListeners();
    await unlockIfNeeded();
    if (!locked) {
      await loadMe();
    }
  }

  Future<void> login({
    required String username,
    required String password,
    required String deviceName,
    required String platform,
    required String appVersion,
  }) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final session = await _apiClient.login(
        username: username,
        password: password,
        deviceName: deviceName,
        platform: platform,
        appVersion: appVersion,
      );
      user = session.user;
      state = AuthState.authenticated;
      locked = false;
    } on ApiException catch (e) {
      error = e.apiMessage;
      state = AuthState.unauthenticated;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    busy = true;
    notifyListeners();
    try {
      await _apiClient.logout();
    } finally {
      await _tokenStore.clear();
      user = null;
      locked = false;
      state = AuthState.unauthenticated;
      busy = false;
      notifyListeners();
    }
  }

  void markBackgrounded() {
    _backgroundedAt = _now();
  }

  Future<void> unlockIfNeeded() async {
    if (!hasSession) {
      return;
    }
    final backgroundedAt = _backgroundedAt;
    final needsLock =
        locked ||
        (backgroundedAt != null &&
            _now().difference(backgroundedAt) >= lockAfter);
    if (!needsLock) {
      return;
    }
    locked = true;
    notifyListeners();
    final ok = await _unlockService.unlock();
    if (ok) {
      locked = false;
      _backgroundedAt = null;
      notifyListeners();
      if (user == null) {
        await loadMe();
      }
    }
  }

  Future<void> loadMe() async {
    try {
      user = await _apiClient.me();
      state = AuthState.authenticated;
    } on ApiException catch (e) {
      if (e.code == 'unauthorized' ||
          e.code == 'invalid_refresh' ||
          e.code == 'session_revoked' ||
          e.code == 'account_disabled') {
        await _tokenStore.clear();
        state = AuthState.unauthenticated;
        user = null;
        locked = false;
      } else {
        error = e.apiMessage;
      }
    }
    notifyListeners();
  }
}
