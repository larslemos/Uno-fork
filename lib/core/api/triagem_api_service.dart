// lib/core/api/triagem_api_service.dart
import 'package:flutter/foundation.dart';
import 'package:uno/core/api/api_service.dart';

class TriagemApiService {
  final ApiService _apiService = ApiService();

  /// Submeter historial escolar (Secção I)
  Future<Map<String, dynamic>> submitSchoolHistory({
    required String childId,
    required String hasRegularAttendance,
    required String hasGradeRetention,
    required String frequentouEscolaAnterior,
    String? homeLanguage,
    String? distanceHomeSchool,
  }) async {
    return await _apiService.submitSchoolHistory(
      childId: childId,
      hasRegularAttendance: hasRegularAttendance,
      hasGradeRetention: hasGradeRetention,
      frequentouEscolaAnterior: frequentouEscolaAnterior,
      homeLanguage: homeLanguage,
      distanceHomeSchool: distanceHomeSchool,
    );
  }

  /// Submeter secção de visão (Secção II)
  Future<Map<String, dynamic>> submitVision({
    required String childId,
    String? dificuldadeGeral,
    String? usaAuxilio,
    String? tipoAuxilioVisual,
    String? identificaExpressoesFaciais,
    String? interpretaSimbolosEscolares,
  }) async {
    return await _apiService.submitVision(
      childId: childId,
      dificuldadeGeral: dificuldadeGeral,
      usaAuxilio: usaAuxilio,
      tipoAuxilioVisual: tipoAuxilioVisual,
      identificaExpressoesFaciais: identificaExpressoesFaciais,
      interpretaSimbolosEscolares: interpretaSimbolosEscolares,
    );
  }

  /// Submeter secção de audição (Secção III)
  Future<Map<String, dynamic>> submitHearing({
    required String childId,
    String? dificuldade,
    String? usaAparelho,
    String? leituraLabial,
    String? repeticaoParaCompreender,
  }) async {
    return await _apiService.submitHearing(
      childId: childId,
      dificuldade: dificuldade,
      usaAparelho: usaAparelho,
      leituraLabial: leituraLabial,
      repeticaoParaCompreender: repeticaoParaCompreender,
    );
  }

  /// Submeter secção de mobilidade (Secção IV)
  Future<Map<String, dynamic>> submitMobility({
    required String childId,
    String? mobEntry,
    String? dificuldadeEscadas,
    String? usaDispositivo,
    String? motricidadeFina,
    String? mobEvitaTarefas,
  }) async {
    return await _apiService.submitMobility(
      childId: childId,
      mobEntry: mobEntry,
      dificuldadeEscadas: dificuldadeEscadas,
      usaDispositivo: usaDispositivo,
      motricidadeFina: motricidadeFina,
      mobEvitaTarefas: mobEvitaTarefas,
    );
  }

  /// Submeter secção de cognição (Secção V)
  Future<Map<String, dynamic>> submitCognition({
    required String childId,
    String? cogEntry,
    String? cogAEntry,
    String? dificuldadeConcentracao,
    String? cogBEntry,
    String? cogCEntry,
    String? leituraFluente,
  }) async {
    return await _apiService.submitCognition(
      childId: childId,
      cogEntry: cogEntry,
      cogAEntry: cogAEntry,
      dificuldadeConcentracao: dificuldadeConcentracao,
      cogBEntry: cogBEntry,
      cogCEntry: cogCEntry,
      leituraFluente: leituraFluente,
    );
  }

  /// Submeter secção de comunicação (Secção VI)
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
    return await _apiService.submitCommunication(
      childId: childId,
      comEntry: comEntry,
      comAEntry: comAEntry,
      dificuldadeExpressaoOral: dificuldadeExpressaoOral,
      comBEntry: comBEntry,
      comCEntry: comCEntry,
      usaLinguagemAlternativa: usaLinguagemAlternativa,
      linguagemAlternativa: linguagemAlternativa,
    );
  }

  /// Submeter secção de autonomia (Secção VII)
  Future<Map<String, dynamic>> submitAutonomy({
    required String childId,
    String? autEntry,
    String? dificuldadeAutocuidado,
    String? autonomiaAlimentacao,
    String? autocuidadoHigiene,
    String? usaApoioAutocuidado,
    String? sinaisRegressao,
  }) async {
    return await _apiService.submitAutonomy(
      childId: childId,
      autEntry: autEntry,
      dificuldadeAutocuidado: dificuldadeAutocuidado,
      autonomiaAlimentacao: autonomiaAlimentacao,
      autocuidadoHigiene: autocuidadoHigiene,
      usaApoioAutocuidado: usaApoioAutocuidado,
      sinaisRegressao: sinaisRegressao,
    );
  }

  /// Buscar triagens da criança
  Future<List<Map<String, dynamic>>> getChildTriages(String childId) async {
    final triages = <Map<String, dynamic>>[];

    try {
      final response = await _apiService.getChildDetails(childId);
      triages.addAll(_extractTriages(response));
    } catch (e) {
      debugPrint('Erro ao buscar triagens nos detalhes da criança: $e');
    }

    triages.sort((a, b) {
      final aDate = _parseDate(a['updated_at'] ?? a['created_at']);
      final bDate = _parseDate(b['updated_at'] ?? b['created_at']);
      return bDate.compareTo(aDate);
    });

    return triages;
  }

  List<Map<String, dynamic>> _extractTriages(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is List) {
      return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
    }

    if (data is Map) {
      if (data['triages'] is List) {
        return (data['triages'] as List)
            .whereType<Map>()
            .map(Map<String, dynamic>.from)
            .toList();
      }

      if (data['data'] is List) {
        return (data['data'] as List)
            .whereType<Map>()
            .map(Map<String, dynamic>.from)
            .toList();
      }

      if (_looksLikeTriage(data)) {
        return [Map<String, dynamic>.from(data)];
      }
    }

    if (response['triages'] is List) {
      return (response['triages'] as List)
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
    }

    return [];
  }

  bool _looksLikeTriage(Map<dynamic, dynamic> data) {
    const sectionKeys = {
      'school_history',
      'vision',
      'hearing',
      'mobility',
      'cognition',
      'communication',
      'autonomy',
      'mental_health',
    };

    return sectionKeys.any((key) => data[key] is Map);
  }

  /// Submeter uma secção completa usando o payload já mapeado para a API.
  Future<Map<String, dynamic>> submitSectionPayload({
    required String childId,
    required String sectionKey,
    required Map<String, dynamic> payload,
  }) async {
    return await _apiService.submitGuardianTriageSection(
      childId: childId,
      endpoint: _endpointParaSecao(sectionKey),
      sectionKey: sectionKey,
      payload: payload,
    );
  }

  DateTime _parseDate(dynamic value) {
    return DateTime.tryParse(value?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _endpointParaSecao(String sectionKey) {
    const endpoints = {
      'school_history': 'school-history',
      'vision': 'vision',
      'hearing': 'hearing',
      'mobility': 'mobility',
      'cognition': 'cognition',
      'communication': 'communication',
      'autonomy': 'autonomy',
      'mental_health': 'mental-health',
    };
    final endpoint = endpoints[sectionKey];
    if (endpoint == null) {
      throw ApiException('Secção não suportada pela API mobile: $sectionKey');
    }
    return endpoint;
  }
}
