import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _error;
  final ApiService _apiService = ApiService();

  static const String _userKey = 'user_data';
  static const String _tokenKey = 'auth_token';

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int? get playerId => _user?.playerId;
  String? get userId => _user?.id;
  ApiService get apiService => _apiService;

  /// Essaie de se reconnecter automatiquement au démarrage
  Future<bool> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString(_userKey);
    final token = prefs.getString(_tokenKey);

    if (userData == null || token == null) {
      return false;
    }

    try {
      final json = jsonDecode(userData);
      _user = User.fromJson(json);
      _user = _user!.copyWith(token: token);
      _apiService.setAuthToken(token);
      notifyListeners();
      return true;
    } catch (e) {
      await _clearStoredData();
      return false;
    }
  }

  /// Login avec email et mot de passe via l'API
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Validation locale
      if (email.isEmpty || password.isEmpty) {
        _error = 'Email et mot de passe requis';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (password.length < 6) {
        _error = 'Le mot de passe doit contenir au moins 6 caractères';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Appel API
      final response = await _apiService.login(email, password);

      if (!response.success) {
        _error = response.message.isNotEmpty
            ? response.message
            : 'Email ou mot de passe incorrect';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Parser les données utilisateur
      _user = User.fromJson(response.data);

      debugPrint('🔐 User connecté: id=${_user?.id}, username="${_user?.username}", firstName="${_user?.firstName}", displayName="${_user?.displayName}", email=${_user?.email}');

      if (_user?.token != null) {
        _apiService.setAuthToken(_user!.token);
        await _saveUserData();
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Erreur de connexion: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Inscription via l'API
  Future<bool> register(
    String email,
    String username,
    String password,
    String firstname,
    String lastname,
    String birthDate,
    String phoneNumber,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Validation locale
      if (email.isEmpty ||
          username.isEmpty ||
          password.isEmpty ||
          firstname.isEmpty ||
          lastname.isEmpty ||
          birthDate.isEmpty ||
          phoneNumber.isEmpty) {
        _error = 'Tous les champs sont requis';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (password.length < 6) {
        _error = 'Le mot de passe doit contenir au moins 6 caractères';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (username.length < 3) {
        _error = 'Le nom d\'utilisateur doit contenir au moins 3 caractères';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Appel API
      final response = await _apiService.register(
        email: email,
        password: password,
        username: username,
        firstname: firstname,
        lastname: lastname,
        birthDate: birthDate,
        phoneNumber: phoneNumber,
        location: null, // Explicitement null pour éviter la contrainte de la BD
      );

      if (!response.success) {
        _error = response.message.isNotEmpty
            ? response.message
            : 'Erreur lors de l\'inscription';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Parser les données utilisateur
      _user = User.fromJson(response.data);

      if (_user?.token != null) {
        _apiService.setAuthToken(_user!.token);
        await _saveUserData();
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Erreur d\'inscription: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _user = null;
    _error = null;
    _apiService.setAuthToken(null);
    await _clearStoredData();
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> _saveUserData() async {
    if (_user == null) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(_user!.toJson()));
    if (_user!.token != null) {
      await prefs.setString(_tokenKey, _user!.token!);
    }
  }

  Future<void> _clearStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await prefs.remove(_tokenKey);
  }
}
