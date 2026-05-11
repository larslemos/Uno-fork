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

  /// Finalizar triagem (marcar como completa)
  Future<Map<String, dynamic>> completeTriage({
    required String childId,
    String? observations,
  }) async {
    // Buscar triagens da criança
    final triages = await getChildTriages(childId);

    if (triages.isNotEmpty) {
      // Pega a triagem mais recente
      final triageId = triages.first['id'];

      return await _apiService.updateTriage(
        triageId.toString(),
        markAsComplete: true,
        observations: observations,
      );
    } else {
      // Se não existir triagem, cria uma nova
      return await _apiService.createTriage(
        childId: childId,
        markAsComplete: true,
        observations: observations,
      );
    }
  }

  /// Buscar triagens da criança
  Future<List<Map<String, dynamic>>> getChildTriages(String childId) async {
    try {
      final response = await _apiService.getTriages(childId: childId);
      if (response.containsKey('data')) {
        final data = response['data'];
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data.containsKey('data')) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      return [];
    } catch (e) {
      debugPrint('Erro ao buscar triagens: $e');
      return [];
    }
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

  String _endpointParaSecao(String sectionKey) {
    const endpoints = {
      'school_history': 'school-history',
      'vision': 'vision',
      'hearing': 'hearing',
      'mobility': 'mobility',
      'cognition': 'cognition',
      'communication': 'communication',
      'autonomy': 'autonomy',
    };
    return endpoints[sectionKey] ?? sectionKey.replaceAll('_', '-');
  }

  /// Criar nova triagem (caso não exista)
  Future<Map<String, dynamic>> createNewTriage({
    required String childId,
    String? entityId,
    String? observations,
  }) async {
    return await _apiService.createTriage(
      childId: childId,
      entityId: entityId,
      observations: observations,
    );
  }
}
