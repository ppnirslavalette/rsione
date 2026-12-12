import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'core/config.dart';
import 'data/api_client.dart';
import 'data/models.dart';
import 'data/repository.dart';

/// Status sesi aplikasi.
enum SessionStatus { loading, signedOut, signedIn }

/// Penyimpanan sesi aplikasi dan akses repositori aktif.
class AppState extends ChangeNotifier {
  AppState() {
    _api = ApiClient();
    _repo = ProductionRepository(_api);
    _restore();
  }

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  static const _tokenKey = 'auth_token';
  static const _demoKey = AppConfig.demoModeKey;

  late ApiClient _api;
  late AppRepository _repo;

  SessionStatus _status = SessionStatus.loading;
  EmployeeProfile? _profile;
  String? _error;
  String _pendingName = '';

  AppRepository get repo => _repo;
  SessionStatus get status => _status;
  EmployeeProfile? get profile => _profile;
  String? get error => _error;
  bool get isDemo => _repo.isDemo;
  String get pendingName => _pendingName;

  /// Masih menunggu kode OTP dari pengguna.
  bool get awaitingOtp => !_repo.isDemo && _repo.requiresMfa;

  void _useDemo() {
    _api = ApiClient();
    _repo = DemoRepository();
  }

  void _useProduction() {
    _api = ApiClient();
    _repo = ProductionRepository(_api);
  }

  Future<void> _restore() async {
    try {
      final demo = await _storage.read(key: _demoKey) == 'true';
      if (demo) {
        _useDemo();
        _profile = await _repo.restoreSession();
        _status = SessionStatus.signedIn;
        notifyListeners();
        return;
      }

      final token = await _storage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) {
        _api.setToken(token);
        final restored = await _repo.restoreSession();
        if (restored != null) {
          _profile = restored;
          _status = SessionStatus.signedIn;
          notifyListeners();
          return;
        }
        await _storage.delete(key: _tokenKey);
      }
    } on Exception {
      // Sesi tidak dapat dipulihkan; pengguna diarahkan ke login.
    }
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  Future<void> login({
    required String name,
    required String password,
    String? otp,
    bool demo = false,
  }) async {
    _error = null;
    _pendingName = name;

    if (demo != isDemo) {
      if (demo) {
        _useDemo();
      } else {
        _useProduction();
      }
      await _storage.write(key: _demoKey, value: demo ? 'true' : 'false');
    }

    try {
      final p = await _repo.login(name, password, otp: otp);
      _profile = p;
      final token = _repo.token;
      if (!demo && token != null && token.isNotEmpty) {
        await _storage.write(key: _tokenKey, value: token);
      }
      _status = SessionStatus.signedIn;
      notifyListeners();
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> logout() async {
    await _repo.logout();
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _demoKey);
    _profile = null;
    _useProduction();
    _status = SessionStatus.signedOut;
    notifyListeners();
  }
}
