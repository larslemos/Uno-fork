import 'package:flutter/material.dart';
import 'api_service.dart';

/// Gerenciador centralizado de autenticação
class AuthManager {
  static final AuthManager _instance = AuthManager._internal();

  factory AuthManager() {
    return _instance;
  }

  AuthManager._internal();

  final ApiService _apiService = ApiService();

  // Listeners para mudanças de estado de autenticação
  final List<Function(bool isAuthenticated)> _listeners = [];

  // Callback para redirecionar quando token expira
  VoidCallback? _onTokenExpired;

  /// Registrar listener para mudanças de autenticação
  void addAuthListener(Function(bool isAuthenticated) listener) {
    _listeners.add(listener);
  }

  /// Remover listener
  void removeAuthListener(Function(bool isAuthenticated) listener) {
    _listeners.remove(listener);
  }

  /// Definir callback para quando token expira
  void setOnTokenExpired(VoidCallback callback) {
    _onTokenExpired = callback;
    // Também registrar no ApiService para interceptar tokens expirados em requisições
    ApiService.setOnTokenExpired(() async {
      callback();
    });
  }

  /// Notificar todos os listeners
  void _notifyListeners(bool isAuthenticated) {
    for (var listener in _listeners) {
      listener(isAuthenticated);
    }
  }

  /// Fazer login
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _apiService.login(
        identifier: identifier,
        password: password,
      );

      // Login bem sucedido
      _notifyListeners(true);
      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Fazer logout
  Future<void> logout() async {
    try {
      await _apiService.logout();
    } finally {
      await _apiService.clearAllData();
      _notifyListeners(false);
    }
  }

  /// Lidar com token expirado
  Future<void> handleTokenExpired() async {
    // Limpar dados locais
    await _apiService.clearAllData();

    // Notificar listeners
    _notifyListeners(false);

    // Chamar callback para redirecionar
    _onTokenExpired?.call();
  }

  /// Verificar se está autenticado
  Future<bool> isAuthenticated() {
    return _apiService.isAuthenticated();
  }

  /// Obter token
  Future<String?> getToken() {
    return _apiService.getToken();
  }

  /// Obter dados do utilizador
  Future<Map<String, dynamic>?> getUserData() {
    return _apiService.getUserData();
  }

  /// Obter instância da API
  ApiService get apiService => _apiService;

  /// Limpar tudo
  Future<void> clear() async {
    await _apiService.clearAllData();
    _listeners.clear();
    _onTokenExpired = null;
  }
}
