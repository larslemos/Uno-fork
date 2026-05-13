// lib/services/triagem_service.dart
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:uno/core/api/api_service.dart' show ValidationException;
import 'package:uno/core/api/triagem_api_service.dart';
import 'package:uno/models/triagem_models.dart';

class TriagemService {
  static final TriagemService _instance = TriagemService._internal();
  factory TriagemService() => _instance;
  TriagemService._internal();

  final TriagemApiService _apiService = TriagemApiService();

  static const String _perguntasPath = 'assets/data/perguntas_triagem.json';

  // Cache das perguntas (é global, não muda por educando)
  List<SecaoTriagem>? _secoes;

  // Cache de respostas por educando - CHAVE: educandoId
  final Map<String, List<SecaoTriagem>> _respostasCache = {};
  final Map<String, Set<String>> _secoesConcluidasCache = {};
  final Map<String, Map<String, Map<String, dynamic>>> _payloadsEnviadosCache =
      {};

  // ============================================================
  // CARREGAR PERGUNTAS DO JSON (global)
  // ============================================================

  Future<List<SecaoTriagem>> carregarPerguntas() async {
    if (_secoes != null) return _secoes!;

    try {
      final jsonString = await rootBundle.loadString(_perguntasPath);
      final Map<String, dynamic> data = json.decode(jsonString);

      final secoes =
          (data['secoes'] as List?)
              ?.map((s) => SecaoTriagem.fromJson(s))
              .toList() ??
          [];

      _secoes = _unirSecoesDuplicadas(secoes);

      return _secoes!;
    } catch (e) {
      debugPrint('Erro ao carregar perguntas: $e');
      return [];
    }
  }

  List<SecaoTriagem> _unirSecoesDuplicadas(List<SecaoTriagem> secoes) {
    final merged = <String, SecaoTriagem>{};

    for (final secao in secoes) {
      final existing = merged[secao.codigo];
      if (existing == null) {
        merged[secao.codigo] = secao;
        continue;
      }

      merged[secao.codigo] = SecaoTriagem(
        codigo: existing.codigo,
        nome: existing.nome,
        ordem: existing.ordem,
        perguntas: [...existing.perguntas, ...secao.perguntas],
      );
    }

    final result = merged.values.toList()
      ..sort((a, b) => a.ordem.compareTo(b.ordem));
    return result;
  }

  /// Carregar respostas salvas para um educando específico
  Future<void> carregarRespostasSalvas(String educandoId) async {
    if (_secoes == null) {
      await carregarPerguntas();
    }

    // Criar uma cópia profunda das seções para este educando
    final secoesCopia = _secoes!.map((secao) => _copiaSecao(secao)).toList();
    final secoesConcluidasAnteriores =
        _secoesConcluidasCache[educandoId] ?? <String>{};

    _respostasCache[educandoId] = secoesCopia;
    _secoesConcluidasCache[educandoId] = Set<String>.from(
      secoesConcluidasAnteriores,
    );

    await _carregarRespostasDoBackend(educandoId);
    _aplicarPayloadsEnviadosEmMemoria(educandoId);
  }

  Future<void> _carregarRespostasDoBackend(String educandoId) async {
    try {
      final triages = await _apiService.getChildTriages(educandoId);
      if (triages.isEmpty) {
        debugPrint('ℹ️ Backend não devolveu triagens para $educandoId');
        return;
      }

      final triage = triages.first;
      debugPrint('📥 Triagem carregada do backend: ${triage.keys.toList()}');
      _debugWgssScreening(triage);
      final secoes = _respostasCache[educandoId];
      if (secoes == null) return;

      for (final secao in secoes) {
        final sectionKey = _mapearSecaoParaApi(secao.codigo);
        if (!_isSecaoSuportadaPelaApiMobile(sectionKey)) continue;

        final sectionData = _extrairSecaoDoBackend(triage, sectionKey);
        if (sectionData is! Map) {
          debugPrint('ℹ️ Backend não devolveu dados para $sectionKey');
          continue;
        }

        final data = Map<String, dynamic>.from(sectionData);
        debugPrint('📥 Secção $sectionKey do backend: $data');
        var carregouRespostaDaSecao = false;
        for (final pergunta in secao.perguntas) {
          final backendKey = _normalizarCampoBackendParaLeitura(
            sectionKey,
            pergunta.codigoBackend,
          );
          if (backendKey.isEmpty || !data.containsKey(backendKey)) continue;

          final value = data[backendKey];
          if (value == null || value.toString().isEmpty) continue;

          carregouRespostaDaSecao = true;
          final resposta = _normalizarValorBackendParaUi(value.toString());
          if (pergunta.tipo == TipoPergunta.register) {
            pergunta.setResposta(
              'resposta_aberta',
              respostaAbertaValor: resposta,
            );
          } else {
            pergunta.setResposta(resposta);
          }
        }

        if (carregouRespostaDaSecao) {
          _secoesConcluidasCache
              .putIfAbsent(educandoId, () => <String>{})
              .add(secao.codigo);
        }
      }
    } catch (e) {
      debugPrint('Erro ao carregar respostas do backend: $e');
    }
  }

  dynamic _extrairSecaoDoBackend(
    Map<String, dynamic> triage,
    String sectionKey,
  ) {
    final directSection = triage[sectionKey];
    if (directSection is Map) return directSection;

    final wgss = triage['wgss_screening'];
    if (wgss is Map) {
      final wgssMap = Map<String, dynamic>.from(wgss);
      final wgssSection = wgss[sectionKey];
      if (wgssSection is Map) return wgssSection;

      for (final alias in _aliasesDeSecaoNoBackend[sectionKey] ?? const []) {
        final section = wgssMap[alias];
        if (section is Map) return section;
      }

      final allowedFields = _camposPermitidosPorSecao[sectionKey];
      if (allowedFields != null &&
          allowedFields.any((field) => wgssMap.containsKey(field))) {
        return wgssMap;
      }
    }

    return directSection;
  }

  void _debugWgssScreening(Map<String, dynamic> triage) {
    final wgss = triage['wgss_screening'];
    if (wgss is Map) {
      debugPrint('📥 wgss_screening do backend: ${wgss.keys.toList()}');
    } else if (wgss != null) {
      debugPrint('📥 wgss_screening do backend não é objeto: $wgss');
    }
  }

  /// Criar uma cópia profunda de uma seção
  SecaoTriagem _copiaSecao(SecaoTriagem original) {
    return SecaoTriagem(
      codigo: original.codigo,
      nome: original.nome,
      ordem: original.ordem,
      perguntas: original.perguntas.map((p) => _copiaPergunta(p)).toList(),
    );
  }

  /// Criar uma cópia profunda de uma pergunta
  PerguntaTriagem _copiaPergunta(PerguntaTriagem original) {
    return PerguntaTriagem(
      codigo: original.codigo,
      questao: original.questao,
      tipo: original.tipo,
      codigoBackend: original.codigoBackend,
      visivelSe: original.visivelSe,
      opcoes: original.opcoes.map((o) => _copiaOpcao(o)).toList(),
      estrategiaPedagogica: original.estrategiaPedagogica,
      planoFamiliar: original.planoFamiliar,
      recomendacaoEspecialista: original.recomendacaoEspecialista,
      notificacaoObrigatoria: original.notificacaoObrigatoria,
    );
  }

  OpcaoResposta _copiaOpcao(OpcaoResposta original) {
    return OpcaoResposta(
      valor: original.valor,
      sinaliza: original.sinaliza,
      severidade: original.severidade,
      ordem: original.ordem,
      proximaPergunta: original.proximaPergunta,
      proximaSubSecao: original.proximaSubSecao,
      proximaAcao: original.proximaAcao,
      fimDaSessao: original.fimDaSessao,
    );
  }

  /// Obter as seções com respostas para um educando específico
  List<SecaoTriagem> getSecoesPorEducando(String educandoId) {
    return _respostasCache[educandoId] ?? [];
  }

  /// Buscar seção por código para um educando específico
  SecaoTriagem? buscarSecaoPorCodigo(String educandoId, String codigo) {
    final secoes = _respostasCache[educandoId];
    if (secoes == null) return null;

    return secoes.firstWhere(
      (s) => s.codigo == codigo,
      orElse: () => secoes.first,
    );
  }

  /// Buscar pergunta por código para um educando específico
  PerguntaTriagem? buscarPergunta(String educandoId, String codigo) {
    final secoes = _respostasCache[educandoId];
    if (secoes == null) return null;

    for (var secao in secoes) {
      for (var pergunta in secao.perguntas) {
        if (pergunta.codigo == codigo) {
          return pergunta;
        }
      }
    }
    return null;
  }

  // ============================================================
  // SKIP LOGIC (Visibilidade condicional)
  // ============================================================

  bool isPerguntaVisivel(
    PerguntaTriagem pergunta,
    Map<String, String?> respostas,
  ) {
    if (pergunta.visivelSe == null || pergunta.visivelSe == 'sempre_visivel') {
      return true;
    }

    final condition = pergunta.visivelSe!;

    if (condition.contains(" or ")) {
      final parts = condition.split(" or ").map((s) => s.trim()).toList();
      for (var part in parts) {
        if (_avaliaCondicao(part, respostas)) return true;
      }
      return false;
    }

    if (condition.contains(" and ")) {
      final parts = condition.split(" and ").map((s) => s.trim()).toList();
      for (var part in parts) {
        if (!_avaliaCondicao(part, respostas)) return false;
      }
      return true;
    }

    return _avaliaCondicao(condition, respostas);
  }

  bool _avaliaCondicao(String condition, Map<String, String?> respostas) {
    if (condition.contains("!=")) {
      final parts = condition
          .split("!=")
          .map((s) => s.trim().replaceAll("'", ""))
          .toList();
      if (parts.length == 2) {
        final resposta = respostas[parts[0]];
        return resposta != parts[1];
      }
    }

    if (condition.contains("==")) {
      final parts = condition
          .split("==")
          .map((s) => s.trim().replaceAll("'", ""))
          .toList();
      if (parts.length == 2) {
        final resposta = respostas[parts[0]];
        return resposta == parts[1];
      }
    }

    return true;
  }

  // ============================================================
  // SALVAR RESPOSTAS
  // ============================================================

  Future<void> salvarResposta(
    String educandoId,
    String perguntaCodigo,
    String valor, {
    String? respostaAberta,
  }) async {
    final pergunta = buscarPergunta(educandoId, perguntaCodigo);
    if (pergunta != null) {
      pergunta.setResposta(valor, respostaAbertaValor: respostaAberta);
    }
  }

  Future<void> marcarSecaoConcluida(
    String educandoId,
    String secaoCodigo,
  ) async {
    _secoesConcluidasCache
        .putIfAbsent(educandoId, () => <String>{})
        .add(secaoCodigo);

    final secao = buscarSecaoPorCodigo(educandoId, secaoCodigo);
    if (secao == null) return;

    final payload = <String, dynamic>{};
    for (final pergunta in secao.perguntas) {
      if (!pergunta.temResposta || pergunta.codigoBackend.isEmpty) continue;

      final valor = pergunta.respostaExibida;
      if (valor.isNotEmpty) {
        payload[pergunta.codigoBackend] = valor;
      }
    }

    if (payload.isNotEmpty) {
      final sectionKey = _mapearSecaoParaApi(secao.codigo);
      final normalizedPayload = _isSecaoSuportadaPelaApiMobile(sectionKey)
          ? _prepararPayloadParaApi(sectionKey, payload)
          : _prepararPayloadParaScreening(sectionKey, payload);

      if (normalizedPayload.isNotEmpty) {
        _registrarPayloadEnviado(educandoId, secao.codigo, normalizedPayload);
      }
    }
  }

  bool isSecaoConcluida(String educandoId, String secaoCodigo) {
    return _secoesConcluidasCache[educandoId]?.contains(secaoCodigo) ?? false;
  }

  // ============================================================
  // ESTATÍSTICAS POR EDUCANDO
  // ============================================================

  Map<String, dynamic> getEstatisticas(String educandoId) {
    final secoes = _respostasCache[educandoId];
    if (secoes == null) return {};

    final estatisticas = <String, dynamic>{
      'totalPerguntas': 0,
      'respondidas': 0,
      'percentual': 0.0,
      'porSecao': <String, dynamic>{},
    };

    for (var secao in secoes) {
      final secaoStats = {
        'total': secao.totalPerguntas,
        'respondidas': secao.perguntasRespondidas,
        'percentual': secao.percentualConcluido,
        'status': secao.status.name,
      };
      estatisticas['porSecao'][secao.nome] = secaoStats;
      estatisticas['totalPerguntas'] += secao.totalPerguntas;
      estatisticas['respondidas'] += secao.perguntasRespondidas;
    }

    estatisticas['percentual'] = estatisticas['totalPerguntas'] > 0
        ? estatisticas['respondidas'] / estatisticas['totalPerguntas']
        : 0.0;

    return estatisticas;
  }

  DateTime? getUltimaAtualizacaoSecao(String educandoId, String secaoNome) {
    final secoes = _respostasCache[educandoId];
    if (secoes == null) return null;

    DateTime? ultimaData;
    final secao = secoes.firstWhere(
      (s) => s.nome == secaoNome,
      orElse: () => secoes.first,
    );

    for (var pergunta in secao.perguntas) {
      if (pergunta.ultimaAtualizacao != null) {
        if (ultimaData == null ||
            pergunta.ultimaAtualizacao!.isAfter(ultimaData)) {
          ultimaData = pergunta.ultimaAtualizacao;
        }
      }
    }

    return ultimaData;
  }

  // ============================================================
  // RESETAR RESPOSTAS DE UM EDUCANDO
  // ============================================================

  Future<void> resetarRespostasEducando(String educandoId) async {
    // Limpar cache
    _respostasCache.remove(educandoId);
    _secoesConcluidasCache.remove(educandoId);
    _payloadsEnviadosCache.remove(educandoId);

    // Recarregar respostas a partir do backend
    await carregarRespostasSalvas(educandoId);
  }

  // ============================================================
  // BACKEND
  // ============================================================

  Future<void> sincronizarBackend() async {
    for (final entry in _respostasCache.entries) {
      await _carregarRespostasDoBackend(entry.key);
    }
  }

  Future<void> finalizarTriagem(String childId, {String? observations}) async {
    debugPrint(
      'ℹ️ API mobile Guardian não documenta endpoint para marcar triagem como completa.',
    );
  }

  Future<void> enviarSecaoCompleta(String childId, String secaoCodigo) async {
    final secao = buscarSecaoPorCodigo(childId, secaoCodigo);
    if (secao == null) return;

    final payload = <String, dynamic>{};
    for (final pergunta in secao.perguntas) {
      if (!pergunta.temResposta || pergunta.codigoBackend.isEmpty) continue;

      final valor = pergunta.respostaExibida;
      if (valor.isNotEmpty) {
        payload[pergunta.codigoBackend] = valor;
      }
    }

    if (payload.isEmpty) return;

    final sectionKey = _mapearSecaoParaApi(secao.codigo);
    if (!_isSecaoSuportadaPelaApiMobile(sectionKey)) {
      throw Exception(
        'A secção "${secao.nome}" não tem endpoint Guardian documentado.',
      );
    }

    final apiPayload = _prepararPayloadParaApi(sectionKey, payload);
    if (apiPayload.isEmpty) return;

    debugPrint('📤 Secção ${secao.codigo} payload normalizado: $apiPayload');

    try {
      await _apiService.submitSectionPayload(
        childId: childId,
        sectionKey: sectionKey,
        payload: apiPayload,
      );
      _registrarPayloadEnviado(childId, secao.codigo, apiPayload);
    } on ValidationException {
      final rawPayload = _prepararPayloadPermitidoSemNormalizar(
        sectionKey,
        payload,
      );
      if (_payloadsIguais(apiPayload, rawPayload)) rethrow;

      debugPrint(
        '📤 Retry Secção ${secao.codigo} payload original: $rawPayload',
      );
      await _apiService.submitSectionPayload(
        childId: childId,
        sectionKey: sectionKey,
        payload: rawPayload,
      );
      _registrarPayloadEnviado(childId, secao.codigo, rawPayload);
    }
    debugPrint('✅ Secção ${secao.codigo} enviada para o backend');
  }

  void _registrarPayloadEnviado(
    String childId,
    String secaoCodigo,
    Map<String, dynamic> payload,
  ) {
    _payloadsEnviadosCache.putIfAbsent(
      childId,
      () => <String, Map<String, dynamic>>{},
    )[secaoCodigo] = Map<String, dynamic>.from(
      payload,
    );
    _secoesConcluidasCache
        .putIfAbsent(childId, () => <String>{})
        .add(secaoCodigo);
  }

  void _aplicarPayloadsEnviadosEmMemoria(String educandoId) {
    final payloadsPorSecao = _payloadsEnviadosCache[educandoId];
    if (payloadsPorSecao == null || payloadsPorSecao.isEmpty) return;

    final secoes = _respostasCache[educandoId];
    if (secoes == null) return;

    for (final entry in payloadsPorSecao.entries) {
      SecaoTriagem? secao;
      for (final item in secoes) {
        if (item.codigo == entry.key) {
          secao = item;
          break;
        }
      }

      if (secao == null) continue;

      final payload = entry.value;
      for (final pergunta in secao.perguntas) {
        final backendKey = _normalizarCampoBackendParaLeitura(
          _mapearSecaoParaApi(secao.codigo),
          pergunta.codigoBackend,
        );
        final value = payload[backendKey];
        if (value == null || value.toString().isEmpty) continue;
        final resposta = _normalizarValorBackendParaUi(value.toString());

        if (pergunta.tipo == TipoPergunta.register) {
          pergunta.setResposta(
            'resposta_aberta',
            respostaAbertaValor: resposta,
          );
        } else {
          pergunta.setResposta(resposta);
        }
      }

      _secoesConcluidasCache
          .putIfAbsent(educandoId, () => <String>{})
          .add(secao.codigo);
    }
  }

  String _normalizarCampoBackendParaLeitura(
    String sectionKey,
    String codigoBackend,
  ) {
    if (codigoBackend.isEmpty) return codigoBackend;

    final aliases = _aliasesPorSecao[sectionKey];
    if (aliases == null) return codigoBackend;

    return aliases[codigoBackend] ?? codigoBackend;
  }

  String _normalizarValorBackendParaUi(String value) {
    switch (value) {
      case 'Não consegue de forma alguma':
        return 'Não consegue';
      default:
        return value;
    }
  }

  Map<String, dynamic> _prepararPayloadParaScreening(
    String sectionKey,
    Map<String, dynamic> payload,
  ) {
    if (sectionKey == 'mental_health') {
      return Map<String, dynamic>.from(payload);
    }

    return _prepararPayloadParaApi(sectionKey, payload);
  }

  bool _isSecaoSuportadaPelaApiMobile(String sectionKey) {
    return _camposPermitidosPorSecao.containsKey(sectionKey);
  }

  Map<String, dynamic> _prepararPayloadParaApi(
    String sectionKey,
    Map<String, dynamic> payload,
  ) {
    final normalized = Map<String, dynamic>.from(payload);
    final aliases = _aliasesPorSecao[sectionKey] ?? const <String, String>{};

    for (final entry in aliases.entries) {
      final value = normalized.remove(entry.key);
      if (value != null) {
        normalized[entry.value] = value;
      }
    }

    final allowedFields = _camposPermitidosPorSecao[sectionKey];
    if (allowedFields == null) return {};

    normalized.updateAll((key, value) {
      return _normalizarValorParaApi(sectionKey, key, value);
    });

    normalized.removeWhere((key, value) {
      return !allowedFields.contains(key) ||
          value == null ||
          value.toString().isEmpty;
    });
    return normalized;
  }

  Map<String, dynamic> _prepararPayloadPermitidoSemNormalizar(
    String sectionKey,
    Map<String, dynamic> payload,
  ) {
    final normalized = Map<String, dynamic>.from(payload);
    final aliases = _aliasesPorSecao[sectionKey] ?? const <String, String>{};

    for (final entry in aliases.entries) {
      final value = normalized.remove(entry.key);
      if (value != null) {
        normalized[entry.value] = value;
      }
    }

    final allowedFields = _camposPermitidosPorSecao[sectionKey];
    if (allowedFields == null) return {};

    normalized.removeWhere((key, value) {
      return !allowedFields.contains(key) ||
          value == null ||
          value.toString().isEmpty;
    });
    return normalized;
  }

  bool _payloadsIguais(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  dynamic _normalizarValorParaApi(
    String sectionKey,
    String key,
    dynamic value,
  ) {
    if (value == null) return null;

    final text = value.toString().trim();
    if (text.isEmpty) return null;

    if (_camposDeFrequenciaPorSecao[sectionKey]?.contains(key) ?? false) {
      return _dificuldadeParaFrequencia(text);
    }

    if (_camposAutonomiaPorCapacidade.contains(key)) {
      return _capacidadeParaDificuldade(text);
    }

    if (_camposDeDificuldadePorSecao[sectionKey]?.contains(key) ?? false) {
      return _normalizarDificuldade(text);
    }

    if (sectionKey == 'mental_health') {
      return text;
    }

    return text;
  }

  String _dificuldadeParaFrequencia(String value) {
    switch (value) {
      case 'Nenhuma dificuldade':
        return 'Nunca';
      case 'Alguma dificuldade':
        return 'Às vezes';
      case 'Muita dificuldade':
        return 'Frequentemente';
      case 'Não consegue':
      case 'Não consegue de forma alguma':
        return 'Sempre';
      default:
        return value;
    }
  }

  String _normalizarDificuldade(String value) {
    switch (value) {
      case 'Não consegue':
        return 'Não consegue de forma alguma';
      default:
        return value;
    }
  }

  String _capacidadeParaDificuldade(String value) {
    switch (value) {
      case 'Sim':
        return 'Nenhuma dificuldade';
      case 'Parcialmente':
        return 'Alguma dificuldade';
      case 'Não':
        return 'Não consegue';
      default:
        return value;
    }
  }

  static const Map<String, Set<String>> _camposPermitidosPorSecao = {
    'school_history': {
      'has_regular_attendance',
      'has_grade_retention',
      'frequentou_escola_anterior',
      'home_language',
      'distance_home_school',
    },
    'vision': {
      'dificuldade_geral',
      'usa_auxilio',
      'tipo_auxilio_visual',
      'identifica_expressoes_faciais',
      'interpreta_simbolos_escolares',
    },
    'hearing': {
      'dificuldade',
      'usa_aparelho',
      'leitura_labial',
      'repeticao_para_compreender',
    },
    'mobility': {
      'mob_entry',
      'dificuldade_escadas',
      'usa_dispositivo',
      'motricidade_fina',
      'mob_evita_tarefas',
    },
    'cognition': {
      'cog_entry',
      'cog_a_entry',
      'dificuldade_concentracao',
      'cog_b_entry',
      'cog_c_entry',
      'leitura_fluente',
    },
    'communication': {
      'com_entry',
      'com_a_entry',
      'dificuldade_expressao_oral',
      'com_b_entry',
      'com_c_entry',
      'usa_linguagem_alternativa',
      'linguagem_alternativa',
    },
    'autonomy': {
      'aut_entry',
      'dificuldade_autocuidado',
      'autonomia_alimentacao',
      'autocuidado_higiene',
      'usa_apoio_autocuidado',
      'sinais_regressao',
    },
    'mental_health': {
      'sm_a_entry',
      'sm_recusa_actividades',
      'sm_evita_colegas',
      'sm_recusa_espacos',
      'sm_queixas_barriga',
      'sm_queixas_cabeca',
      'sm_queixas_nauseas',
      'sm_b_entry',
      'sm_apagado_energia',
      'sm_perdeu_interesse',
      'sm_deixou_interagir',
      'sm_lento_movimentos',
      'sm_cansaco_excessivo',
      'sm_tristeza_freq',
      'sm_choro_sem_motivo',
      'sm_sem_expressao',
      'sm_c_entry',
      'sm_perturbado_mudancas',
      'sm_perturbado_professor',
      'sm_balanca_corpo',
      'sm_bate_maos',
      'sm_repete_frases',
      'sm_alinha_objetos',
      'sm_d_entry',
      'sm_nao_brinca',
      'sm_nao_partilha',
      'sm_sem_iniciativa',
      'sm_nao_percebe_emocoes',
      'sm_nao_percebe_brincadeira',
      'sm_excluido_grupos',
      'sm_rejeitado',
      'sm_bullying',
      'sm_tratado_inadequadamente',
      'sm_e_entry',
      'sm_agride_fisicamente',
      'sm_grita_insulta',
      'sm_destroe_materiais',
      'sm_mais_retraido',
      'sm_mais_agressivo',
      'sm_mais_agitado',
    },
  };

  static const Map<String, Set<String>> _camposDeFrequenciaPorSecao = {
    'hearing': {'leitura_labial', 'repeticao_para_compreender'},
    'cognition': {'dificuldade_concentracao'},
  };

  static const Map<String, Set<String>> _camposDeDificuldadePorSecao = {
    'vision': {
      'dificuldade_geral',
      'identifica_expressoes_faciais',
      'interpreta_simbolos_escolares',
    },
    'hearing': {'dificuldade'},
    'mobility': {'mob_entry', 'dificuldade_escadas', 'motricidade_fina'},
    'cognition': {
      'cog_entry',
      'cog_a_entry',
      'cog_b_entry',
      'cog_c_entry',
      'leitura_fluente',
    },
    'communication': {
      'com_entry',
      'com_a_entry',
      'dificuldade_expressao_oral',
      'com_b_entry',
      'com_c_entry',
    },
    'autonomy': {'aut_entry', 'dificuldade_autocuidado'},
  };

  static const Set<String> _camposAutonomiaPorCapacidade = {
    'autonomia_alimentacao',
    'autocuidado_higiene',
  };

  static const Map<String, Map<String, String>> _aliasesPorSecao = {
    'school_history': {
      'frequencia_regular': 'has_regular_attendance',
      'retencao_escolar': 'has_grade_retention',
      'escola_anterior': 'frequentou_escola_anterior',
      'lingua_familiar': 'home_language',
    },
    'hearing': {'aud_dificuldade_geral': 'dificuldade'},
    'communication': {
      'com_d_entry': 'usa_linguagem_alternativa',
      'tipo_caa': 'linguagem_alternativa',
    },
    'autonomy': {
      'aut_a_entry': 'dificuldade_autocuidado',
      'alimentacao_autonoma': 'autonomia_alimentacao',
      'higiene_autonoma': 'autocuidado_higiene',
      'usa_adaptacoes_autocuidado': 'usa_apoio_autocuidado',
      'regressao_comportamental': 'sinais_regressao',
    },
  };

  static const Map<String, List<String>> _aliasesDeSecaoNoBackend = {
    'vision': ['visual', 'visao', 'vision_screening'],
    'hearing': ['audicao', 'hearing_screening'],
    'mobility': ['mobilidade', 'mobility_screening'],
    'cognition': ['cognicao', 'cognition_screening'],
    'communication': ['comunicacao', 'communication_screening'],
    'autonomy': ['autonomia', 'autonomy_screening'],
    'mental_health': ['saude_mental', 'mental_health_screening'],
  };

  String _mapearSecaoParaApi(String codigo) {
    const map = {
      'I': 'school_history',
      'II': 'vision',
      'III': 'hearing',
      'IV': 'mobility',
      'V': 'cognition',
      'VI': 'communication',
      'VII': 'autonomy',
      'VIII': 'mental_health',
    };
    return map[codigo] ?? codigo;
  }

  Future<void> dispose() async {}
}
