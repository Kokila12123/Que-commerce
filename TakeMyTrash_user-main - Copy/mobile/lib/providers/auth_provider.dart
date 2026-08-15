import 'package:flutter/foundation.dart';
import '../core/network/socket_service.dart';
import '../core/services/mock_data_service.dart';
import '../core/storage/secure_storage.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  bool _isInitializing = true;
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _error;

  UserModel? get user => _user;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get error => _error;

  Future<void> loadUser() async {
    _isInitializing = true;
    notifyListeners();

    try {
      final token = await SecureStorageService.getAccessToken();
      if (token == null) {
        // Auto-login default demo user for frictionless standalone presentation
        _user = MockDataService.instance.defaultUser;
        _isAuthenticated = true;
        await SecureStorageService.saveTokens(
          accessToken: 'mock_access_token_demo',
          refreshToken: 'mock_refresh_token_demo',
        );
        MockDataService.instance.setCurrentUser(_user);
        await SocketService.connect();
      } else {
        _user = MockDataService.instance.currentUser ?? MockDataService.instance.defaultUser;
        _isAuthenticated = true;
        await SocketService.connect();
      }
    } catch (_) {
      await SecureStorageService.clearTokens();
      _isAuthenticated = false;
      _user = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> login({String? email, String? phone, required String password}) async {
    _error = null;
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 300));
      
      final demo = MockDataService.instance.defaultUser;
      _user = UserModel(
        id: demo.id,
        name: demo.name,
        email: email ?? demo.email,
        phone: phone ?? demo.phone,
        avatarUrl: demo.avatarUrl,
        isVerified: true,
        createdAt: demo.createdAt,
      );

      MockDataService.instance.setCurrentUser(_user);

      await SecureStorageService.saveTokens(
        accessToken: 'mock_access_token_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'mock_refresh_token_${DateTime.now().millisecondsSinceEpoch}',
      );

      _isAuthenticated = true;
      await SocketService.connect();
    } catch (e) {
      _error = 'Login failed. Please check your inputs.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _error = null;
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 300));

      _user = UserModel(
        id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        email: email,
        phone: phone,
        avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
        isVerified: true,
        createdAt: DateTime.now(),
      );

      MockDataService.instance.setCurrentUser(_user);

      await SecureStorageService.saveTokens(
        accessToken: 'mock_access_token_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'mock_refresh_token_${DateTime.now().millisecondsSinceEpoch}',
      );

      _isAuthenticated = true;
      await SocketService.connect();
    } catch (e) {
      _error = 'Registration failed. Please try again.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await SecureStorageService.clearTokens();
      SocketService.disconnect();
      _user = null;
      _isAuthenticated = false;
    } finally {
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
  }) async {
    if (_user == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 300));
      _user = _user!.copyWith(
        name: name,
        email: email,
        phone: phone,
        avatarUrl: avatarUrl,
      );
      MockDataService.instance.setCurrentUser(_user);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool verifyCurrentPassword(String password) {
    return MockDataService.instance.verifyPassword(password);
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 300));
      final isValid = MockDataService.instance.verifyPassword(currentPassword);
      return isValid;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String sendOtp(String destination, String channel) {
    return MockDataService.instance.sendOtp(destination, channel);
  }

  bool verifyOtp(String destination, String otp) {
    return MockDataService.instance.verifyOtp(destination, otp);
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}


