// lib/services/triagem_service.dart
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uno/core/api/triagem_api_service.dart';
import 'package:uno/models/triagem_models.dart';

class TriagemService {
  static final TriagemService _instance = TriagemService._internal();
  factory TriagemService() => _instance;
  TriagemService._internal();

  final TriagemApiService _apiService = TriagemApiService();

  static const String _perguntasPath = 'assets/data/perguntas_triagem.json';
  static const String _storageEducandoKey = 'triagem_educando_';
  static const String _syncQueueKey = 'triagem_sync_queue';
  static const String _completedSectionPrefix = 'completed_secao_';

  // Cache das perguntas (é global, não muda por educando)
  List<SecaoTriagem>? _secoes;

  // Cache de respostas por educando - CHAVE: educandoId
  final Map<String, List<SecaoTriagem>> _respostasCache = {};
  final Map<String, Set<String>> _secoesConcluidasCache = {};

  bool _isSyncing = false;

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

    // Verificar se já temos cache para este educando
    if (_respostasCache.containsKey(educandoId)) {
      await _carregarRespostasDoBackend(educandoId);
      return;
    }

    // Criar uma cópia profunda das seções para este educando
    final secoesCopia = _secoes!.map((secao) => _copiaSecao(secao)).toList();

    final prefs = await SharedPreferences.getInstance();
    _carregarSecoesConcluidasDoStorage(educandoId, prefs);

    for (var secao in secoesCopia) {
      for (var pergunta in secao.perguntas) {
        final key = '$_storageEducandoKey${educandoId}_${pergunta.codigo}';
        final respostaString = prefs.getString(key);

        if (respostaString != null) {
          try {
            final respostaData = json.decode(respostaString);
            pergunta.setResposta(
              respostaData['valor'],
              respostaAbertaValor: respostaData['respostaAberta'],
            );
          } catch (e) {
            // Ignorar erros de parsing
          }
        }
      }
    }

    _respostasCache[educandoId] = secoesCopia;
    await _carregarRespostasDoBackend(educandoId);
  }

  void _carregarSecoesConcluidasDoStorage(
    String educandoId,
    SharedPreferences prefs,
  ) {
    final prefix = '$_storageEducandoKey$educandoId$_completedSectionPrefix';
    final completed = prefs
        .getKeys()
        .where((key) => key.startsWith(prefix) && (prefs.getBool(key) ?? false))
        .map((key) => key.replaceFirst(prefix, ''))
        .toSet();

    _secoesConcluidasCache[educandoId] = completed;
  }

  Future<void> _carregarRespostasDoBackend(String educandoId) async {
    try {
      final triages = await _apiService.getChildTriages(educandoId);
      if (triages.isEmpty) return;

      final triage = triages.first;
      final secoes = _respostasCache[educandoId];
      if (secoes == null) return;

      for (final secao in secoes) {
        final sectionKey = _mapearSecaoParaApi(secao.codigo);
        final sectionData = triage[sectionKey];
        if (sectionData is! Map) continue;

        final data = Map<String, dynamic>.from(sectionData);
        var carregouRespostaDaSecao = false;
        for (final pergunta in secao.perguntas) {
          final backendKey = pergunta.codigoBackend;
          if (backendKey.isEmpty || !data.containsKey(backendKey)) continue;

          final value = data[backendKey];
          if (value == null || value.toString().isEmpty) continue;

          carregouRespostaDaSecao = true;
          final resposta = value.toString();
          if (pergunta.tipo == TipoPergunta.register) {
            pergunta.setResposta(
              'resposta_aberta',
              respostaAbertaValor: resposta,
            );
            await _salvarRespostaLocal(
              educandoId,
              pergunta.codigo,
              'resposta_aberta',
              resposta,
            );
          } else {
            pergunta.setResposta(resposta);
            await _salvarRespostaLocal(
              educandoId,
              pergunta.codigo,
              resposta,
              null,
            );
          }
        }

        if (carregouRespostaDaSecao) {
          await marcarSecaoConcluida(educandoId, secao.codigo);
        }
      }
    } catch (e) {
      debugPrint('Erro ao carregar respostas do backend: $e');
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
    // Salvar localmente
    await _salvarRespostaLocal(
      educandoId,
      perguntaCodigo,
      valor,
      respostaAberta,
    );

    // Atualizar cache do educando
    final pergunta = buscarPergunta(educandoId, perguntaCodigo);
    if (pergunta != null) {
      pergunta.setResposta(valor, respostaAbertaValor: respostaAberta);
    }

    // Enviar para o backend (fila)
    await _adicionarNaFilaSync(
      educandoId,
      perguntaCodigo,
      valor,
      respostaAberta,
    );

    await _sincronizarBackend();
  }

  Future<void> _salvarRespostaLocal(
    String educandoId,
    String perguntaCodigo,
    String valor,
    String? respostaAberta,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_storageEducandoKey${educandoId}_$perguntaCodigo';

    final respostaData = {
      'valor': valor,
      'respostaAberta': respostaAberta,
      'data': DateTime.now().toIso8601String(),
    };

    await prefs.setString(key, json.encode(respostaData));
  }

  Future<void> marcarSecaoConcluida(
    String educandoId,
    String secaoCodigo,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key =
        '$_storageEducandoKey$educandoId$_completedSectionPrefix$secaoCodigo';

    await prefs.setBool(key, true);
    _secoesConcluidasCache
        .putIfAbsent(educandoId, () => <String>{})
        .add(secaoCodigo);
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

    // Limpar storage
    await _limparStorageEducando(educandoId);

    // Recarregar respostas (vazias)
    await carregarRespostasSalvas(educandoId);
  }

  Future<void> _limparStorageEducando(String educandoId) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = '$_storageEducandoKey${educandoId}_';
    final keys = prefs.getKeys();

    for (var key in keys) {
      if (key.startsWith(prefix)) {
        await prefs.remove(key);
      }
    }
  }

  // ============================================================
  // SINCRONIZAÇÃO (simplificada)
  // ============================================================

  Future<void> sincronizarBackend() async {
    await _sincronizarBackend();
  }

  Future<void> _sincronizarBackend() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = _getSyncQueue(prefs);

      if (queue.isEmpty) {
        _isSyncing = false;
        return;
      }

      final secoesPendentes = <String, Set<String>>{};
      for (final item in queue) {
        final educandoId = item['educandoId']?.toString();
        final perguntaCodigo = item['perguntaCodigo']?.toString();
        if (educandoId == null || perguntaCodigo == null) continue;

        final secao = _buscarSecaoDaPergunta(educandoId, perguntaCodigo);
        if (secao == null) continue;

        secoesPendentes
            .putIfAbsent(educandoId, () => <String>{})
            .add(secao.codigo);
      }

      for (final entry in secoesPendentes.entries) {
        for (final secaoCodigo in entry.value) {
          await enviarSecaoCompleta(entry.key, secaoCodigo);
        }
      }

      await prefs.remove(_syncQueueKey);
    } catch (e) {
      debugPrint('Erro na sincronização: $e');
    } finally {
      _isSyncing = false;
    }
  }

  List<Map<String, dynamic>> _getSyncQueue(SharedPreferences prefs) {
    final queueString = prefs.getString(_syncQueueKey);
    if (queueString == null) return [];
    try {
      return List<Map<String, dynamic>>.from(json.decode(queueString));
    } catch (e) {
      return [];
    }
  }

  Future<void> _adicionarNaFilaSync(
    String educandoId,
    String perguntaCodigo,
    String valor,
    String? respostaAberta,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = _getSyncQueue(prefs);

    queue.add({
      'educandoId': educandoId,
      'perguntaCodigo': perguntaCodigo,
      'valor': valor,
      'respostaAberta': respostaAberta,
      'timestamp': DateTime.now().toIso8601String(),
    });

    await prefs.setString(_syncQueueKey, json.encode(queue));
  }

  Future<void> finalizarTriagem(String childId, {String? observations}) async {
    await _sincronizarBackend();
    await _apiService.completeTriage(
      childId: childId,
      observations: observations,
    );
    debugPrint('✅ Triagem finalizada na app guardian');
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
      debugPrint('ℹ️ Secção $sectionKey guardada localmente na app guardian.');
      return;
    }

    final apiPayload = _prepararPayloadParaApi(sectionKey, payload);
    if (apiPayload.isEmpty) return;

    await _apiService.submitSectionPayload(
      childId: childId,
      sectionKey: sectionKey,
      payload: apiPayload,
    );
    debugPrint('✅ Secção ${secao.codigo} enviada para o backend');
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

    if (text == 'Não consegue de forma alguma') {
      return 'Não consegue';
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
  };

  static const Map<String, Set<String>> _camposDeFrequenciaPorSecao = {
    'hearing': {'leitura_labial', 'repeticao_para_compreender'},
    'cognition': {'dificuldade_concentracao'},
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

  SecaoTriagem? _buscarSecaoDaPergunta(
    String educandoId,
    String perguntaCodigo,
  ) {
    final secoes = _respostasCache[educandoId];
    if (secoes == null) return null;

    for (final secao in secoes) {
      if (secao.perguntas.any(
        (pergunta) => pergunta.codigo == perguntaCodigo,
      )) {
        return secao;
      }
    }
    return null;
  }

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

  Future<void> dispose() async {
    await _sincronizarBackend();
  }
}
