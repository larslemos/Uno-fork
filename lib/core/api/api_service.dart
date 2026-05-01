import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uno/core/api/env_config.dart';

// Forward declaration para evitar circular dependency
typedef TokenExpiredCallback = Future<void> Function();

class ApiService {
  // ✅ URL VEM DO .env - NÃO FICA VISÍVEL NO CÓDIGO!
  static String get _baseUrl => EnvConfig.baseUrl;
  static int get _timeout => EnvConfig.timeout;

  final http.Client _client = http.Client();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Chaves para armazenamento seguro
  static const String _tokenKey = 'access_token';
  static const String _userKey = 'user_data';

  // Token em memória para acesso rápido
  String? _cachedToken;

  // Callback para quando token expira
  static TokenExpiredCallback? _onTokenExpired;

  // Setter para o callback
  static void setOnTokenExpired(TokenExpiredCallback callback) {
    _onTokenExpired = callback;
  }

  // Headers padrão
  Future<Map<String, String>> _getHeaders({bool requiresAuth = false}) async {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (requiresAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // ==================== AUTH ENDPOINTS ====================

  /// Login do utilizador
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final headers = await _getHeaders();

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/auth/login'),
      headers: headers,
      body: jsonEncode({'identifier': identifier, 'password': password}),
    );

    final result = _handleResponse(response);

    // Se login bem sucedido e tem token, salva
    if (result.containsKey('data') &&
        result['data'].containsKey('access_token')) {
      final token = result['data']['access_token'];
      await saveToken(token);

      if (result['data'].containsKey('user')) {
        await saveUserData(result['data']['user']);
      }
    }

    return result;
  }

  /// Registo de Guardian
  Future<Map<String, dynamic>> registerGuardian({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    String? dateOfBirth,
    String? gender,
    String? idNumber,
    String? address,
    String? province,
    String? district,
    String? relationship,
  }) async {
    final headers = await _getHeaders();

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/auth/register-guardian'),
      headers: headers,
      body: jsonEncode({
        'full_name': fullName,
        'email': email,
        'password': password,
        'phone': phone,
        if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
        if (gender != null) 'gender': gender,
        if (idNumber != null) 'id_number': idNumber,
        if (address != null) 'address': address,
        if (province != null) 'province': province,
        if (district != null) 'district': district,
        if (relationship != null) 'relationship': relationship,
      }),
    );

    final result = _handleResponse(response);

    // Salva token e dados do usuário após registo
    if (result.containsKey('data') &&
        result['data'].containsKey('access_token')) {
      final token = result['data']['access_token'];
      await saveToken(token);

      if (result['data'].containsKey('user')) {
        await saveUserData(result['data']['user']);
      }
    }

    return result;
  }

  /// Logout
  Future<void> logout() async {
    try {
      final headers = await _getHeaders(requiresAuth: true);
      await _client.post(
        Uri.parse('$_baseUrl/api/auth/logout'),
        headers: headers,
      );
    } finally {
      await clearAllData();
    }
  }

  /// Buscar dados do utilizador autenticado
  Future<Map<String, dynamic>> getMe() async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.get(
      Uri.parse('$_baseUrl/api/auth/me'),
      headers: headers,
    );

    final result = _handleResponse(response);

    if (result.containsKey('data')) {
      await saveUserData(result['data']);
    }

    return result;
  }

  /// Esqueci a password - enviar email
  Future<void> forgotPassword({required String email}) async {
    final headers = await _getHeaders();

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/auth/forgot-password'),
      headers: headers,
      body: jsonEncode({'email': email}),
    );

    _handleResponse(response);
  }

  /// Reset password
  Future<void> resetPassword({
    required String id,
    required String hash,
    required String signature,
    required String expires,
    required String password,
  }) async {
    final headers = await _getHeaders();

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/auth/reset-password'),
      headers: headers,
      body: jsonEncode({
        'id': id,
        'hash': hash,
        'signature': signature,
        'expires': expires,
        'password': password,
      }),
    );

    _handleResponse(response);
  }

  /// Verificar email (via deep link)
  Future<void> verifyEmail({
    required String id,
    required String hash,
    required String signature,
    required String expires,
  }) async {
    final headers = await _getHeaders();

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/auth/verify-email'),
      headers: headers,
      body: jsonEncode({
        'id': id,
        'hash': hash,
        'signature': signature,
        'expires': expires,
      }),
    );

    _handleResponse(response);
  }

  // ==================== GUARDIAN: CHILDREN ====================

  /// Listar crianças do guardian
  Future<Map<String, dynamic>> getMyChildren() async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.get(
      Uri.parse('$_baseUrl/api/guardian/my-children'),
      headers: headers,
    );

    return _handleResponse(response);
  }

  /// Detalhe de uma criança
  Future<Map<String, dynamic>> getChildDetails(String childId) async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.get(
      Uri.parse('$_baseUrl/api/guardian/children/$childId'),
      headers: headers,
    );

    return _handleResponse(response);
  }

  /// Registar nova criança
  Future<Map<String, dynamic>> registerChild({
    required String fullName,
    required String dateOfBirth,
    required String gender,
    String? entityId,
    String? gradeId,
    String? classroomId,
    String? gradeLevel,
    String? phone,
    String? idNumber,
    String? address,
    String? province,
    String? district,
    String? neighborhood,
    String? rupCode,
    bool? hasPriorDiagnosis,
    String? priorDiagnosisDescription,
    bool? dataSharingConsent,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/children'),
      headers: headers,
      body: jsonEncode({
        'full_name': fullName,
        'date_of_birth': dateOfBirth,
        'gender': gender,
        if (entityId != null) 'entity_id': entityId,
        if (gradeId != null) 'grade_id': gradeId,
        if (classroomId != null) 'classroom_id': classroomId,
        if (gradeLevel != null) 'grade_level': gradeLevel,
        if (phone != null) 'phone': phone,
        if (idNumber != null) 'id_number': idNumber,
        if (address != null) 'address': address,
        if (province != null) 'province': province,
        if (district != null) 'district': district,
        if (neighborhood != null) 'neighborhood': neighborhood,
        if (rupCode != null) 'rup_code': rupCode,
        if (hasPriorDiagnosis != null) 'has_prior_diagnosis': hasPriorDiagnosis,
        if (priorDiagnosisDescription != null)
          'prior_diagnosis_description': priorDiagnosisDescription,
        if (dataSharingConsent != null)
          'data_sharing_consent': dataSharingConsent,
      }),
    );

    return _handleResponse(response);
  }

  /// Listar escolas disponíveis
  Future<Map<String, dynamic>> getSchools() async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.get(
      Uri.parse('$_baseUrl/api/guardian/schools'),
      headers: headers,
    );

    return _handleResponse(response);
  }

  /// Listar classes disponíveis
  Future<Map<String, dynamic>> getGrades() async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.get(
      Uri.parse('$_baseUrl/api/guardian/grades'),
      headers: headers,
    );

    return _handleResponse(response);
  }

  // ==================== PROFILE UPDATE ENDPOINTS ====================

  /// Atualizar dados da pessoa (perfil)
  Future<Map<String, dynamic>> updatePerson(
    Map<String, dynamic> personData,
  ) async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.put(
      Uri.parse('$_baseUrl/api/person/me'),
      headers: headers,
      body: jsonEncode(personData),
    );

    final result = _handleResponse(response);

    // Atualizar dados do usuário em cache
    if (result.containsKey('data')) {
      final currentUser = await getUserData() ?? {};
      final updatedUser = {...currentUser, 'person': result['data']};
      await saveUserData(updatedUser);
    }

    return result;
  }

  /// Atualizar dados do usuário (email, etc)
  Future<Map<String, dynamic>> updateUser(Map<String, dynamic> userData) async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.put(
      Uri.parse('$_baseUrl/api/user/me'),
      headers: headers,
      body: jsonEncode(userData),
    );

    final result = _handleResponse(response);

    // Atualizar dados do usuário em cache
    if (result.containsKey('data')) {
      final currentUser = await getUserData() ?? {};
      final updatedUser = {...currentUser, 'user': result['data']};
      await saveUserData(updatedUser);
    }

    return result;
  }

  /// Atualizar avatar/foto de perfil
  Future<Map<String, dynamic>> updateAvatar(String avatarUrl) async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.put(
      Uri.parse('$_baseUrl/api/person/me/avatar'),
      headers: headers,
      body: jsonEncode({'avatar': avatarUrl}),
    );

    return _handleResponse(response);
  }

  /// Alterar senha
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client.put(
      Uri.parse('$_baseUrl/api/user/me/password'),
      headers: headers,
      body: jsonEncode({
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': newPasswordConfirmation,
      }),
    );

    return _handleResponse(response);
  }

  // ==================== UTILITÁRIOS ====================

  /// Guardar token após login
  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: _tokenKey, value: token);
    _cachedToken = token;
  }

  /// Recuperar token
  Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    _cachedToken = await _secureStorage.read(key: _tokenKey);
    return _cachedToken;
  }

  /// Guardar dados do utilizador
  Future<void> saveUserData(Map<String, dynamic> userData) async {
    await _secureStorage.write(key: _userKey, value: jsonEncode(userData));
  }

  /// Recuperar dados do utilizador
  Future<Map<String, dynamic>?> getUserData() async {
    final data = await _secureStorage.read(key: _userKey);
    if (data != null && data.isNotEmpty) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return null;
  }

  /// Remover todos os dados (logout)
  Future<void> clearAllData() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _userKey);
    _cachedToken = null;
  }

  /// Verificar se está autenticado
  Future<bool> isAuthenticated() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  /// Tratamento de respostas HTTP
  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      throw ApiException(
        'Não autenticado. Faça login novamente.',
        statusCode: 401,
      );
    } else if (response.statusCode == 403) {
      throw ApiException(
        'Sem permissão para aceder a este recurso.',
        statusCode: 403,
      );
    } else if (response.statusCode == 404) {
      throw ApiException('Recurso não encontrado.', statusCode: 404);
    } else if (response.statusCode == 419) {
      // Chamar callback para notificar que o token expirou
      _onTokenExpired?.call();
      throw TokenExpiredException(
        'Token expirado. Faça login novamente.',
        statusCode: 419,
      );
    } else if (response.statusCode == 422) {
      final body = jsonDecode(response.body);
      final errors = body['errors'] ?? {};
      throw ValidationException('Erro de validação', errors: errors);
    } else if (response.statusCode == 429) {
      throw ApiException(
        'Muitas requisições. Aguarde um momento.',
        statusCode: 429,
      );
    } else {
      throw ApiException(
        'Erro na requisição: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
  }

  /// Fechar o client (chamar no dispose)
  void dispose() {
    _client.close();
  }
}

// ==================== EXCEPTIONS ====================

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

class ValidationException extends ApiException {
  final Map<String, dynamic> errors;

  ValidationException(String message, {required this.errors}) : super(message);

  @override
  String toString() => 'ValidationException: $message\nErrors: $errors';
}

class TokenExpiredException extends ApiException {
  TokenExpiredException(String message, {int? statusCode})
    : super(message, statusCode: statusCode);

  @override
  String toString() => 'TokenExpiredException: $message (Status: $statusCode)';
}
