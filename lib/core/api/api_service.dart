import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uno/core/api/env_config.dart';

typedef TokenExpiredCallback = Future<void> Function();

class ApiService {
  static String get _baseUrl => EnvConfig.baseUrl;

  final http.Client _client = http.Client();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _tokenKey = 'access_token';
  static const String _userKey = 'user_data';

  String? _cachedToken;

  static TokenExpiredCallback? _onTokenExpired;

  static void setOnTokenExpired(TokenExpiredCallback callback) {
    _onTokenExpired = callback;
  }

  // Headers padrão para mobile
  Future<Map<String, String>> _getHeaders({bool requiresAuth = false}) async {
    try {
      final apiKey = EnvConfig.mobileApiKey;
      debugPrint('🔐 API Key carregada: ${apiKey.substring(0, 10)}...');

      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'X-Mobile-API-Key': apiKey,
        'X-Device-Type': 'mobile',
        'X-App-Version': '1.0.0',
        'X-Platform': 'flutter',
      };

      if (requiresAuth) {
        final token = await getToken();
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
          debugPrint('🔑 Bearer token adicionado ao header');
        } else {
          debugPrint('⚠️ Token não encontrado para requisição autenticada!');
        }
      }

      debugPrint('📋 Headers preparados: ${headers.keys.toList()}');
      return headers;
    } catch (e) {
      debugPrint('❌ ERRO ao carregar headers: $e');
      rethrow;
    }
  }

  // ==================== AUTH ENDPOINTS ====================

  /// Login do utilizador
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    debugPrint('📡 API: POST $_baseUrl/api/auth/mobile/login');
    debugPrint(
      '📡 Credenciais - Identifier: $identifier, Senha: ${'*' * password.length}',
    );

    final headers = await _getHeaders();
    final body = {'identifier': identifier, 'password': password};

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/auth/mobile/login'),
          headers: headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));

    debugPrint('📡 Response status: ${response.statusCode}');

    final result = _handleResponse(response);

    if (result.containsKey('data') &&
        result['data'].containsKey('access_token')) {
      final token = result['data']['access_token'];
      debugPrint('✅ Token recebido');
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
    debugPrint('📡 API: POST $_baseUrl/api/auth/mobile/register-guardian');

    final headers = await _getHeaders();

    final body = {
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
    };

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/auth/mobile/register-guardian'),
          headers: headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));

    final result = _handleResponse(response);

    if (result.containsKey('data') &&
        result['data'].containsKey('access_token')) {
      final token = result['data']['access_token'];
      debugPrint('✅ Token recebido no registro');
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
    debugPrint('📡 API: GET $_baseUrl/api/auth/me');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .get(Uri.parse('$_baseUrl/api/auth/me'), headers: headers)
        .timeout(const Duration(seconds: 30));

    final result = _handleResponse(response);

    if (result.containsKey('data')) {
      await saveUserData(result['data']);
    }

    return result;
  }

  /// Esqueci a password
  Future<void> forgotPassword({required String email}) async {
    debugPrint('📡 API: POST $_baseUrl/api/auth/forgot-password');

    final headers = await _getHeaders();

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/auth/forgot-password'),
          headers: headers,
          body: jsonEncode({'email': email}),
        )
        .timeout(const Duration(seconds: 30));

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
    debugPrint('📡 API: POST $_baseUrl/api/auth/reset-password');

    final headers = await _getHeaders();

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/auth/reset-password'),
          headers: headers,
          body: jsonEncode({
            'id': id,
            'hash': hash,
            'signature': signature,
            'expires': expires,
            'password': password,
            'password_confirmation': password,
          }),
        )
        .timeout(const Duration(seconds: 30));

    _handleResponse(response);
  }

  /// Verificar email (via deep link)
  Future<void> verifyEmail({
    required String id,
    required String hash,
    required String signature,
    required String expires,
  }) async {
    debugPrint('📡 API: POST $_baseUrl/api/auth/verify-email');

    final headers = await _getHeaders();

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/auth/verify-email'),
          headers: headers,
          body: jsonEncode({
            'id': id,
            'hash': hash,
            'signature': signature,
            'expires': expires,
          }),
        )
        .timeout(const Duration(seconds: 30));

    _handleResponse(response);
  }

  // ==================== GUARDIAN: CHILDREN ====================

  Future<Map<String, dynamic>> getMyChildren() async {
    debugPrint('📡 API: GET $_baseUrl/api/guardian/my-children');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .get(Uri.parse('$_baseUrl/api/guardian/my-children'), headers: headers)
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getChildDetails(String childId) async {
    debugPrint('📡 API: GET $_baseUrl/api/guardian/children/$childId');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .get(
          Uri.parse('$_baseUrl/api/guardian/children/$childId'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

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
    debugPrint('📡 API: POST $_baseUrl/api/guardian/children');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .post(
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
            if (hasPriorDiagnosis != null)
              'has_prior_diagnosis': hasPriorDiagnosis,
            if (priorDiagnosisDescription != null)
              'prior_diagnosis_description': priorDiagnosisDescription,
            if (dataSharingConsent != null)
              'data_sharing_consent': dataSharingConsent,
          }),
        )
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getSchools() async {
    debugPrint('📡 API: GET $_baseUrl/api/guardian/schools');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .get(Uri.parse('$_baseUrl/api/guardian/schools'), headers: headers)
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getGrades() async {
    debugPrint('📡 API: GET $_baseUrl/api/guardian/grades');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .get(Uri.parse('$_baseUrl/api/guardian/grades'), headers: headers)
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  // ==================== PROFILE UPDATE ENDPOINTS ====================

  Future<Map<String, dynamic>> updatePerson(
    Map<String, dynamic> personData,
  ) async {
    debugPrint('📡 API: PUT $_baseUrl/api/person/me');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .put(
          Uri.parse('$_baseUrl/api/person/me'),
          headers: headers,
          body: jsonEncode(personData),
        )
        .timeout(const Duration(seconds: 30));

    final result = _handleResponse(response);

    if (result.containsKey('data')) {
      final currentUser = await getUserData() ?? {};
      final updatedUser = {...currentUser, 'person': result['data']};
      await saveUserData(updatedUser);
    }

    return result;
  }

  Future<Map<String, dynamic>> updateUser(Map<String, dynamic> userData) async {
    debugPrint('📡 API: PUT $_baseUrl/api/user/me');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .put(
          Uri.parse('$_baseUrl/api/user/me'),
          headers: headers,
          body: jsonEncode(userData),
        )
        .timeout(const Duration(seconds: 30));

    final result = _handleResponse(response);

    if (result.containsKey('data')) {
      final currentUser = await getUserData() ?? {};
      final updatedUser = {...currentUser, 'user': result['data']};
      await saveUserData(updatedUser);
    }

    return result;
  }

  Future<Map<String, dynamic>> updateAvatar(String avatarUrl) async {
    debugPrint('📡 API: PUT $_baseUrl/api/person/me/avatar');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .put(
          Uri.parse('$_baseUrl/api/person/me/avatar'),
          headers: headers,
          body: jsonEncode({'avatar': avatarUrl}),
        )
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    debugPrint('📡 API: PUT $_baseUrl/api/user/me/password');
    final headers = await _getHeaders(requiresAuth: true);

    final response = await _client
        .put(
          Uri.parse('$_baseUrl/api/user/me/password'),
          headers: headers,
          body: jsonEncode({
            'current_password': currentPassword,
            'password': newPassword,
            'password_confirmation': newPasswordConfirmation,
          }),
        )
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  // ==================== GUARDIAN TRIAGE ENDPOINTS (NESTED STRUCTURE) ====================

  Future<Map<String, dynamic>> submitGuardianTriageSection({
    required String childId,
    required String endpoint,
    required String sectionKey,
    required Map<String, dynamic> payload,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final nestedBody = {'child_id': childId, sectionKey: payload};

    debugPrint('📡 API: POST $_baseUrl/api/guardian/$endpoint');
    debugPrint('📡 Body: $nestedBody');

    final nestedResponse = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/$endpoint'),
      headers: headers,
      body: jsonEncode(nestedBody),
    );

    try {
      return _handleResponse(nestedResponse);
    } on ValidationException {
      final flatBody = {'child_id': childId, ...payload};
      debugPrint(
        '📡 Retry API: POST $_baseUrl/api/guardian/$endpoint com body plano',
      );
      debugPrint('📡 Body: $flatBody');

      final flatResponse = await _client.post(
        Uri.parse('$_baseUrl/api/guardian/$endpoint'),
        headers: headers,
        body: jsonEncode(flatBody),
      );

      return _handleResponse(flatResponse);
    }
  }

  /// Submeter historial escolar (Secção I) - Formato correto com objeto aninhado
  Future<Map<String, dynamic>> submitSchoolHistory({
    required String childId,
    required String hasRegularAttendance,
    required String hasGradeRetention,
    required String frequentouEscolaAnterior,
    String? homeLanguage,
    String? distanceHomeSchool,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'school_history': {
        'has_regular_attendance': hasRegularAttendance,
        'has_grade_retention': hasGradeRetention,
        'frequentou_escola_anterior': frequentouEscolaAnterior,
        if (homeLanguage != null) 'home_language': homeLanguage,
        if (distanceHomeSchool != null)
          'distance_home_school': distanceHomeSchool,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/school-history');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/school-history'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  /// Submeter secção de visão (Secção II) - Formato com objeto aninhado
  Future<Map<String, dynamic>> submitVision({
    required String childId,
    String? dificuldadeGeral,
    String? usaAuxilio,
    String? tipoAuxilioVisual,
    String? identificaExpressoesFaciais,
    String? interpretaSimbolosEscolares,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'vision': {
        if (dificuldadeGeral != null) 'dificuldade_geral': dificuldadeGeral,
        if (usaAuxilio != null) 'usa_auxilio': usaAuxilio,
        if (tipoAuxilioVisual != null) 'tipo_auxilio_visual': tipoAuxilioVisual,
        if (identificaExpressoesFaciais != null)
          'identifica_expressoes_faciais': identificaExpressoesFaciais,
        if (interpretaSimbolosEscolares != null)
          'interpreta_simbolos_escolares': interpretaSimbolosEscolares,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/vision');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/vision'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  // api_service.dart - ADICIONAR ESTE MÉTODO

  /// Buscar usuário por ID do backend
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final headers = await _getHeaders(requiresAuth: true);

      final response = await _client
          .get(Uri.parse('$_baseUrl/api/users/$userId'), headers: headers)
          .timeout(const Duration(seconds: 30));

      final result = _handleResponse(response);
      return result['data'];
    } catch (e) {
      debugPrint('❌ Erro ao buscar usuário: $e');
      return null;
    }
  }

  /// Buscar todos os usuários (exceto o atual)
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final headers = await _getHeaders(requiresAuth: true);
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/api/users/search?q=$query'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 30));

      final result = _handleResponse(response);
      return List<Map<String, dynamic>>.from(result['data'] ?? []);
    } catch (e) {
      debugPrint('❌ Erro ao buscar usuários: $e');
      return [];
    }
  }

  /// Submeter secção de audição (Secção III) - Formato com objeto aninhado
  Future<Map<String, dynamic>> submitHearing({
    required String childId,
    String? dificuldade,
    String? usaAparelho,
    String? leituraLabial,
    String? repeticaoParaCompreender,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'hearing': {
        if (dificuldade != null) 'dificuldade': dificuldade,
        if (usaAparelho != null) 'usa_aparelho': usaAparelho,
        if (leituraLabial != null) 'leitura_labial': leituraLabial,
        if (repeticaoParaCompreender != null)
          'repeticao_para_compreender': repeticaoParaCompreender,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/hearing');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/hearing'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  /// Submeter secção de mobilidade (Secção IV) - Formato com objeto aninhado
  Future<Map<String, dynamic>> submitMobility({
    required String childId,
    String? mobEntry,
    String? dificuldadeEscadas,
    String? usaDispositivo,
    String? motricidadeFina,
    String? mobEvitaTarefas,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'mobility': {
        if (mobEntry != null) 'mob_entry': mobEntry,
        if (dificuldadeEscadas != null)
          'dificuldade_escadas': dificuldadeEscadas,
        if (usaDispositivo != null) 'usa_dispositivo': usaDispositivo,
        if (motricidadeFina != null) 'motricidade_fina': motricidadeFina,
        if (mobEvitaTarefas != null) 'mob_evita_tarefas': mobEvitaTarefas,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/mobility');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/mobility'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  /// Submeter secção de cognição (Secção V) - Formato com objeto aninhado
  Future<Map<String, dynamic>> submitCognition({
    required String childId,
    String? cogEntry,
    String? cogAEntry,
    String? dificuldadeConcentracao,
    String? cogBEntry,
    String? cogCEntry,
    String? leituraFluente,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'cognition': {
        if (cogEntry != null) 'cog_entry': cogEntry,
        if (cogAEntry != null) 'cog_a_entry': cogAEntry,
        if (dificuldadeConcentracao != null)
          'dificuldade_concentracao': dificuldadeConcentracao,
        if (cogBEntry != null) 'cog_b_entry': cogBEntry,
        if (cogCEntry != null) 'cog_c_entry': cogCEntry,
        if (leituraFluente != null) 'leitura_fluente': leituraFluente,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/cognition');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/cognition'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  /// Submeter secção de comunicação (Secção VI) - Formato com objeto aninhado
  Future<Map<String, dynamic>> submitCommunication({
    required String childId,
    String? comEntry,
    String? comAEntry,
    String? dificuldadeExpressaoOral,
    String? comBEntry,
    String? comCEntry,
    String? usaLinguagemAlternativa,
    String? linguagemAlternativa,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'communication': {
        if (comEntry != null) 'com_entry': comEntry,
        if (comAEntry != null) 'com_a_entry': comAEntry,
        if (dificuldadeExpressaoOral != null)
          'dificuldade_expressao_oral': dificuldadeExpressaoOral,
        if (comBEntry != null) 'com_b_entry': comBEntry,
        if (comCEntry != null) 'com_c_entry': comCEntry,
        if (usaLinguagemAlternativa != null)
          'usa_linguagem_alternativa': usaLinguagemAlternativa,
        if (linguagemAlternativa != null)
          'linguagem_alternativa': linguagemAlternativa,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/communication');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/communication'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  /// Submeter secção de autonomia (Secção VII) - Formato com objeto aninhado
  Future<Map<String, dynamic>> submitAutonomy({
    required String childId,
    String? autEntry,
    String? dificuldadeAutocuidado,
    String? autonomiaAlimentacao,
    String? autocuidadoHigiene,
    String? usaApoioAutocuidado,
    String? sinaisRegressao,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = {
      'child_id': childId,
      'autonomy': {
        if (autEntry != null) 'aut_entry': autEntry,
        if (dificuldadeAutocuidado != null)
          'dificuldade_autocuidado': dificuldadeAutocuidado,
        if (autonomiaAlimentacao != null)
          'autonomia_alimentacao': autonomiaAlimentacao,
        if (autocuidadoHigiene != null)
          'autocuidado_higiene': autocuidadoHigiene,
        if (usaApoioAutocuidado != null)
          'usa_apoio_autocuidado': usaApoioAutocuidado,
        if (sinaisRegressao != null) 'sinais_regressao': sinaisRegressao,
      },
    };

    debugPrint('📡 API: POST $_baseUrl/api/guardian/autonomy');
    debugPrint('📡 Body: $body');

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/guardian/autonomy'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  // ==================== TRIAGEM (WGSS) ENDPOINTS ====================

  Future<Map<String, dynamic>> getTriages({
    String? childId,
    String? entityId,
    int? perPage,
    int? page,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final queryParams = <String, String>{};
    if (childId != null) queryParams['child_id'] = childId;
    if (entityId != null) queryParams['entity_id'] = entityId;
    if (perPage != null) queryParams['per_page'] = perPage.toString();
    if (page != null) queryParams['page'] = page.toString();

    final uri = Uri.parse(
      '$_baseUrl/api/screening/triages',
    ).replace(queryParameters: queryParams);
    final response = await _client.get(uri, headers: headers);
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> createTriage({
    required String childId,
    String? entityId,
    String? observations,
    bool? markAsComplete,
    Map<String, dynamic>? vision,
    Map<String, dynamic>? hearing,
    Map<String, dynamic>? mobility,
    Map<String, dynamic>? cognition,
    Map<String, dynamic>? communication,
    Map<String, dynamic>? autonomy,
    Map<String, dynamic>? schoolHistory,
    Map<String, dynamic>? mentalHealth,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = <String, dynamic>{'child_id': childId};
    if (entityId != null) body['entity_id'] = entityId;
    if (observations != null) body['observations'] = observations;
    if (markAsComplete != null) body['mark_as_complete'] = markAsComplete;
    if (vision != null) body['vision'] = vision;
    if (hearing != null) body['hearing'] = hearing;
    if (mobility != null) body['mobility'] = mobility;
    if (cognition != null) body['cognition'] = cognition;
    if (communication != null) body['communication'] = communication;
    if (autonomy != null) body['autonomy'] = autonomy;
    if (schoolHistory != null) body['school_history'] = schoolHistory;
    if (mentalHealth != null) body['mental_health'] = mentalHealth;

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/screening/triages'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getTriage(String triageId) async {
    final headers = await _getHeaders(requiresAuth: true);
    final response = await _client.get(
      Uri.parse('$_baseUrl/api/screening/triages/$triageId'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> updateTriage(
    String triageId, {
    String? observations,
    bool? markAsComplete,
    Map<String, dynamic>? vision,
    Map<String, dynamic>? hearing,
    Map<String, dynamic>? mobility,
    Map<String, dynamic>? cognition,
    Map<String, dynamic>? communication,
    Map<String, dynamic>? autonomy,
    Map<String, dynamic>? schoolHistory,
    Map<String, dynamic>? mentalHealth,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = <String, dynamic>{};
    if (observations != null) body['observations'] = observations;
    if (markAsComplete != null) body['mark_as_complete'] = markAsComplete;
    if (vision != null) body['vision'] = vision;
    if (hearing != null) body['hearing'] = hearing;
    if (mobility != null) body['mobility'] = mobility;
    if (cognition != null) body['cognition'] = cognition;
    if (communication != null) body['communication'] = communication;
    if (autonomy != null) body['autonomy'] = autonomy;
    if (schoolHistory != null) body['school_history'] = schoolHistory;
    if (mentalHealth != null) body['mental_health'] = mentalHealth;

    final response = await _client.put(
      Uri.parse('$_baseUrl/api/screening/triages/$triageId'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getTriageStats() async {
    final headers = await _getHeaders(requiresAuth: true);
    final response = await _client.get(
      Uri.parse('$_baseUrl/api/screening/triages/stats'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getTriageDashboard() async {
    final headers = await _getHeaders(requiresAuth: true);
    final response = await _client.get(
      Uri.parse('$_baseUrl/api/screening/triages/dashboard'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  // ==================== SINALIZAÇÃO ENDPOINTS ====================

  Future<Map<String, dynamic>> getSignalizations({
    String? entityId,
    String? childId,
    String? severity,
    int? perPage,
    int? page,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final queryParams = <String, String>{};
    if (entityId != null) queryParams['entity_id'] = entityId;
    if (childId != null) queryParams['child_id'] = childId;
    if (severity != null) queryParams['severity'] = severity;
    if (perPage != null) queryParams['per_page'] = perPage.toString();
    if (page != null) queryParams['page'] = page.toString();

    final uri = Uri.parse(
      '$_baseUrl/api/screening/signalizations/dashboard',
    ).replace(queryParameters: queryParams);
    final response = await _client.get(uri, headers: headers);
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getSignalizationsSummary() async {
    final headers = await _getHeaders(requiresAuth: true);
    final response = await _client.get(
      Uri.parse('$_baseUrl/api/screening/signalizations/summary'),
      headers: headers,
    );
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getManualSignalizations({
    String? entityId,
    String? childId,
    int? perPage,
    int? page,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final queryParams = <String, String>{};
    if (entityId != null) queryParams['entity_id'] = entityId;
    if (childId != null) queryParams['child_id'] = childId;
    if (perPage != null) queryParams['per_page'] = perPage.toString();
    if (page != null) queryParams['page'] = page.toString();

    final uri = Uri.parse(
      '$_baseUrl/api/screening/manual-signalizations',
    ).replace(queryParameters: queryParams);
    final response = await _client.get(uri, headers: headers);
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> createManualSignalization({
    required String childId,
    required String signalizationDate,
    required String concreteDescription,
    required String concernLevel,
    required String durationObserved,
    required String frequency,
    required String familyInformed,
    List<String>? difficultyAreas,
    List<String>? strategiesTried,
    String? impactLearning,
    String? impactRelationships,
    String? impactBehavior,
    List<String>? requestedSupport,
    String? entityId,
  }) async {
    final headers = await _getHeaders(requiresAuth: true);

    final body = <String, dynamic>{
      'child_id': childId,
      'signalization_date': signalizationDate,
      'concrete_description': concreteDescription,
      'concern_level': concernLevel,
      'duration_observed': durationObserved,
      'frequency': frequency,
      'family_informed': familyInformed,
    };

    if (difficultyAreas != null && difficultyAreas.isNotEmpty)
      body['difficulty_areas'] = difficultyAreas;
    if (strategiesTried != null && strategiesTried.isNotEmpty)
      body['strategies_tried'] = strategiesTried;
    if (impactLearning != null) body['impact_learning'] = impactLearning;
    if (impactRelationships != null)
      body['impact_relationships'] = impactRelationships;
    if (impactBehavior != null) body['impact_behavior'] = impactBehavior;
    if (requestedSupport != null && requestedSupport.isNotEmpty)
      body['requested_support'] = requestedSupport;
    if (entityId != null) body['entity_id'] = entityId;

    final response = await _client.post(
      Uri.parse('$_baseUrl/api/screening/manual-signalizations'),
      headers: headers,
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> getManualSignalization(
    String signalizationId,
  ) async {
    final headers = await _getHeaders(requiresAuth: true);
    final response = await _client.get(
      Uri.parse(
        '$_baseUrl/api/screening/manual-signalizations/$signalizationId',
      ),
      headers: headers,
    );
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> validateResetToken({
    required String id,
    required String hash,
    required String signature,
    required String expires,
  }) async {
    final headers = await _getHeaders();

    final queryParams = {
      'id': id,
      'hash': hash,
      'signature': signature,
      'expires': expires,
    };

    final uri = Uri.parse(
      '$_baseUrl/api/auth/reset-password/validate',
    ).replace(queryParameters: queryParams);
    final response = await _client.get(uri, headers: headers);
    return _handleResponse(response);
  }

  // ==================== UTILITÁRIOS ====================

  Future<void> saveToken(String token) async {
    debugPrint('💾 Salvando token no secure storage...');
    await _secureStorage.write(key: _tokenKey, value: token);
    _cachedToken = token;
    debugPrint('✅ Token salvo com sucesso');
  }

  Future<String?> getToken() async {
    if (_cachedToken != null) {
      return _cachedToken;
    }
    _cachedToken = await _secureStorage.read(key: _tokenKey);
    debugPrint(
      '🔑 Token lido: ${_cachedToken != null ? "ENCONTRADO" : "NÃO ENCONTRADO"}',
    );
    return _cachedToken;
  }

  Future<void> saveUserData(Map<String, dynamic> userData) async {
    await _secureStorage.write(key: _userKey, value: jsonEncode(userData));
  }

  Future<Map<String, dynamic>?> getUserData() async {
    final data = await _secureStorage.read(key: _userKey);
    if (data != null && data.isNotEmpty) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> clearAllData() async {
    debugPrint('🧹 Limpando todos os dados');
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _userKey);
    _cachedToken = null;
    debugPrint('✅ Dados limpos');
  }

  Future<bool> isAuthenticated() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> testApiKey() async {
    try {
      debugPrint('🧪 Testando API Key...');
      final headers = await _getHeaders();

      final response = await _client
          .get(Uri.parse('$_baseUrl/api/health'), headers: headers)
          .timeout(const Duration(seconds: 10));

      return response.statusCode != 401 && response.statusCode != 403;
    } catch (e) {
      debugPrint('🧪 ERRO ao testar: $e');
      return false;
    }
  }

  /// Tratamento de respostas HTTP
  Map<String, dynamic> _handleResponse(http.Response response) {
    debugPrint('📡 _handleResponse: Status ${response.statusCode}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      debugPrint('✅ Resposta de sucesso');
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      debugPrint('⚠️ 401 - Credenciais inválidas ou token expirado');
      _onTokenExpired?.call();
      throw TokenExpiredException(
        'Sessão expirada. Faça login novamente.',
        statusCode: 401,
      );
    } else if (response.statusCode == 403) {
      debugPrint('⚠️ 403 - Sem permissão');
      throw ApiException(
        'Sem permissão para aceder a este recurso.',
        statusCode: 403,
      );
    } else if (response.statusCode == 404) {
      debugPrint('⚠️ 404 - Recurso não encontrado');
      throw ApiException('Recurso não encontrado.', statusCode: 404);
    } else if (response.statusCode == 419) {
      debugPrint('⚠️⚠️⚠️ ERRO 419 - CSRF Token Mismatch');
      throw ApiException(
        'Erro de autenticação. Tente novamente.',
        statusCode: 419,
      );
    } else if (response.statusCode == 422) {
      debugPrint('⚠️ 422 - Erro de validação');
      debugPrint('⚠️ Body: ${response.body}');
      final body = jsonDecode(response.body);
      final errors = body['errors'] ?? {};
      throw ValidationException('Erro de validação', errors: errors);
    } else if (response.statusCode == 429) {
      debugPrint('⚠️ 429 - Muitas requisições');
      throw ApiException(
        'Muitas requisições. Aguarde um momento.',
        statusCode: 429,
      );
    } else {
      debugPrint('❌ Erro não tratado: ${response.statusCode}');
      throw ApiException(
        'Erro na requisição: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
  }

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
