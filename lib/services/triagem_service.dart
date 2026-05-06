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

  // API Service para backend
  final TriagemApiService _apiService = TriagemApiService();

  // Constantes
  static const String _perguntasPath = 'assets/data/perguntas_triagem.json';
  static const String _storageEducandoKey = 'triagem_educando_';
  static const String _syncQueueKey = 'triagem_sync_queue';

  // Cache
  List<SecaoTriagem>? _secoes;
  String? _currentEducandoId;
  bool _isSyncing = false;

  // ============================================================
  // CARREGAR PERGUNTAS DO JSON
  // ============================================================

  Future<List<SecaoTriagem>> carregarPerguntas() async {
    if (_secoes != null) return _secoes!;

    try {
      final jsonString = await rootBundle.loadString(_perguntasPath);
      final Map<String, dynamic> data = json.decode(jsonString);

      _secoes =
          (data['secoes'] as List?)
              ?.map((s) => SecaoTriagem.fromJson(s))
              .toList() ??
          [];

      // Carregar respostas salvas se houver educando ativo
      if (_currentEducandoId != null) {
        await carregarRespostasSalvas(_currentEducandoId!);
      }

      return _secoes!;
    } catch (e) {
      debugPrint('Erro ao carregar perguntas: $e');
      return [];
    }
  }

  // ============================================================
  // BUSCAR PERGUNTAS
  // ============================================================

  SecaoTriagem? buscarSecaoPorCodigo(String codigo) {
    return _secoes?.firstWhere(
      (s) => s.codigo == codigo,
      orElse: () => _secoes!.first,
    );
  }

  SecaoTriagem? buscarSecaoPorNome(String nome) {
    return _secoes?.firstWhere(
      (s) => s.nome == nome,
      orElse: () => _secoes!.first,
    );
  }

  PerguntaTriagem? buscarPergunta(String codigo) {
    for (var secao in _secoes ?? []) {
      for (var pergunta in secao.perguntas) {
        if (pergunta.codigo == codigo) {
          return pergunta;
        }
      }
    }
    return null;
  }

  List<PerguntaTriagem> getTodasPerguntas() {
    final todas = <PerguntaTriagem>[];
    for (var secao in _secoes ?? []) {
      todas.addAll(secao.perguntas);
    }
    return todas;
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

    // Lógica para "or"
    if (condition.contains(" or ")) {
      final parts = condition.split(" or ").map((s) => s.trim()).toList();
      for (var part in parts) {
        if (_avaliaCondicao(part, respostas)) return true;
      }
      return false;
    }

    // Lógica para "and"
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
    // Condição com !=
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

    // Condição com ==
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
  // Mapeamento de Códigos para API
  // ============================================================

  String _mapearPerguntaParaApi(String codigoPergunta) {
    const mapping = {
      // Secção I - Histórico Escolar
      'I1': 'has_regular_attendance',
      'I2': 'has_grade_retention',
      'I3': 'frequentou_escola_anterior',
      'I4': 'home_language',
      'I5': 'distance_home_school',

      // Secção II - Visão
      'II1': 'dificuldade_geral',
      'II2': 'usa_auxilio',
      'II3': 'tipo_auxilio_visual',
      'II4': 'identifica_expressoes_faciais',
      'II5': 'interpreta_simbolos_escolares',

      // Secção III - Audição
      'III1': 'dificuldade',
      'III2': 'usa_aparelho',
      'III3': 'leitura_labial',
      'III4': 'repeticao_para_compreender',

      // Secção IV - Mobilidade
      'IV1': 'mob_entry',
      'IV2': 'dificuldade_escadas',
      'IV3': 'usa_dispositivo',
      'IV4': 'motricidade_fina',
      'IV5': 'mob_evita_tarefas',

      // Secção V - Cognição
      'V1': 'cog_entry',
      'V2': 'cog_a_entry',
      'V3': 'dificuldade_concentracao',
      'V4': 'cog_b_entry',
      'V5': 'cog_c_entry',
      'V6': 'leitura_fluente',

      // Secção VI - Comunicação
      'VI1': 'com_entry',
      'VI2': 'com_a_entry',
      'VI3': 'dificuldade_expressao_oral',
      'VI4': 'com_b_entry',
      'VI5': 'com_c_entry',
      'VI6': 'usa_linguagem_alternativa',
      'VI7': 'linguagem_alternativa',

      // Secção VII - Autonomia
      'VII1': 'aut_entry',
      'VII2': 'dificuldade_autocuidado',
      'VII3': 'autonomia_alimentacao',
      'VII4': 'autocuidado_higiene',
      'VII5': 'usa_apoio_autocuidado',
      'VII6': 'sinais_regressao',

      // Secção VIII - Saúde Mental
      'VIII1': 'sm_a_entry',
      'VIII2': 'sm_b_entry',
      'VIII3': 'sm_c_entry',
      'VIII4': 'sm_d_entry',
      'VIII5': 'sm_e_entry',
      'VIII6': 'sm_recusa_actividades',
      'VIII7': 'sm_evita_colegas',
      'VIII8': 'sm_apagado_energia',
      'VIII9': 'sm_perturbado_mudancas',
      'VIII10': 'sm_nao_brinca',
    };

    return mapping[codigoPergunta] ?? codigoPergunta;
  }

  String _getSecaoCodigoFromPergunta(String perguntaCodigo) {
    if (perguntaCodigo.startsWith('I')) return 'I';
    if (perguntaCodigo.startsWith('II')) return 'II';
    if (perguntaCodigo.startsWith('III')) return 'III';
    if (perguntaCodigo.startsWith('IV')) return 'IV';
    if (perguntaCodigo.startsWith('V')) return 'V';
    if (perguntaCodigo.startsWith('VI')) return 'VI';
    if (perguntaCodigo.startsWith('VII')) return 'VII';
    if (perguntaCodigo.startsWith('VIII')) return 'VIII';
    return '';
  }

  // ============================================================
  // SALVAR RESPOSTAS (Local + Backend)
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

    // Atualizar cache
    final pergunta = buscarPergunta(perguntaCodigo);
    if (pergunta != null && _currentEducandoId == educandoId) {
      pergunta.setResposta(valor, respostaAbertaValor: respostaAberta);
    }

    // Enviar para o backend (fila)
    await _adicionarNaFilaSync(
      educandoId,
      perguntaCodigo,
      valor,
      respostaAberta,
    );

    // Tentar sincronizar imediatamente
    await _sincronizarBackend();
  }

  Future<void> _salvarRespostaLocal(
    String educandoId,
    String perguntaCodigo,
    String valor,
    String? respostaAberta,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '${_storageEducandoKey}${educandoId}_$perguntaCodigo';

    final respostaData = {
      'valor': valor,
      'respostaAberta': respostaAberta,
      'data': DateTime.now().toIso8601String(),
    };

    await prefs.setString(key, json.encode(respostaData));
  }
  // Adicione estes métodos no final do TriagemService

  // ============================================================
  // MÉTODOS ADICIONAIS PARA TriagemScreen
  // ============================================================

  /// Sincronizar dados pendentes com o backend (método público)
  Future<void> sincronizarBackend() async {
    await _sincronizarBackend();
  }

  /// Obter respostas de um educando (síncrono)
  Map<String, String> getRespostasPorEducandoSync(String educandoId) {
    if (_secoes == null) return {};

    final respostas = <String, String>{};

    for (var secao in _secoes!) {
      for (var pergunta in secao.perguntas) {
        if (pergunta.temResposta) {
          final valor = pergunta.respostaAberta ?? pergunta.respostaSelecionada;
          if (valor != null && valor.isNotEmpty) {
            respostas[pergunta.codigo] = valor;
          }
        }
      }
    }

    return respostas;
  }

  /// Obter data da última atualização de uma secção específica
  DateTime? getUltimaAtualizacaoSecao(String educandoId, String secaoNome) {
    if (_secoes == null) return null;

    DateTime? ultimaData;

    // Buscar a secão pelo nome
    final secao = _secoes!.firstWhere(
      (s) => s.nome == secaoNome,
      orElse: () => _secoes!.first,
    );

    // Verificar cada pergunta da secão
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

  /// Verificar se uma secão está completa
  bool isSecaoCompleta(String educandoId, String secaoNome) {
    if (_secoes == null) return false;

    final secao = _secoes!.firstWhere(
      (s) => s.nome == secaoNome,
      orElse: () => _secoes!.first,
    );

    return secao.status == CategoriaStatus.completa;
  }

  /// Obter progresso geral da triagem
  double getProgressoGeral(String educandoId) {
    if (_secoes == null) return 0.0;

    int totalRespondidas = 0;
    int totalPerguntas = 0;

    for (var secao in _secoes!) {
      totalRespondidas += secao.perguntasRespondidas;
      totalPerguntas += secao.totalPerguntas;
    }

    return totalPerguntas > 0 ? totalRespondidas / totalPerguntas : 0.0;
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

  List<Map<String, dynamic>> _getSyncQueue(SharedPreferences prefs) {
    final queueString = prefs.getString(_syncQueueKey);
    if (queueString == null) return [];
    try {
      return List<Map<String, dynamic>>.from(json.decode(queueString));
    } catch (e) {
      return [];
    }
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

      // Agrupar respostas por educando e secão
      final Map<String, Map<String, List<Map<String, dynamic>>>> agrupado = {};

      for (var item in queue) {
        final educandoId = item['educandoId'] as String;
        final perguntaCodigo = item['perguntaCodigo'] as String;
        final secaoCodigo = _getSecaoCodigoFromPergunta(perguntaCodigo);

        agrupado.putIfAbsent(educandoId, () => {});
        agrupado[educandoId]!.putIfAbsent(secaoCodigo, () => []);
        agrupado[educandoId]![secaoCodigo]!.add(item);
      }

      // Enviar cada grupo
      for (var educandoEntry in agrupado.entries) {
        final educandoId = educandoEntry.key;
        final secaoMap = educandoEntry.value;

        for (var secaoEntry in secaoMap.entries) {
          final secaoCodigo = secaoEntry.key;
          final respostas = secaoEntry.value;

          await _enviarRespostasParaBackend(educandoId, secaoCodigo, respostas);
        }
      }

      // Limpar fila após sucesso
      await prefs.remove(_syncQueueKey);
    } catch (e) {
      debugPrint('Erro na sincronização: $e');
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _enviarRespostasParaBackend(
    String educandoId,
    String secaoCodigo,
    List<Map<String, dynamic>> respostas,
  ) async {
    try {
      // Converter respostas para o formato da API
      final payload = <String, dynamic>{};
      for (var resposta in respostas) {
        final perguntaCodigo = resposta['perguntaCodigo'] as String;
        final valor = resposta['valor'] as String;
        final respostaAberta = resposta['respostaAberta'] as String?;

        final apiCampo = _mapearPerguntaParaApi(perguntaCodigo);
        payload[apiCampo] = respostaAberta ?? valor;
      }

      // Enviar conforme a secão
      switch (secaoCodigo) {
        case 'I':
          await _apiService.submitSchoolHistory(
            childId: educandoId,
            hasRegularAttendance: payload['has_regular_attendance'] ?? '',
            hasGradeRetention: payload['has_grade_retention'] ?? '',
            frequentouEscolaAnterior:
                payload['frequentou_escola_anterior'] ?? '',
            homeLanguage: payload['home_language'],
            distanceHomeSchool: payload['distance_home_school'],
          );
          break;

        case 'II':
          await _apiService.submitVision(
            childId: educandoId,
            dificuldadeGeral: payload['dificuldade_geral'],
            usaAuxilio: payload['usa_auxilio'],
            tipoAuxilioVisual: payload['tipo_auxilio_visual'],
            identificaExpressoesFaciais:
                payload['identifica_expressoes_faciais'],
            interpretaSimbolosEscolares:
                payload['interpreta_simbolos_escolares'],
          );
          break;

        case 'III':
          await _apiService.submitHearing(
            childId: educandoId,
            dificuldade: payload['dificuldade'],
            usaAparelho: payload['usa_aparelho'],
            leituraLabial: payload['leitura_labial'],
            repeticaoParaCompreender: payload['repeticao_para_compreender'],
          );
          break;

        case 'IV':
          await _apiService.submitMobility(
            childId: educandoId,
            mobEntry: payload['mob_entry'],
            dificuldadeEscadas: payload['dificuldade_escadas'],
            usaDispositivo: payload['usa_dispositivo'],
            motricidadeFina: payload['motricidade_fina'],
            mobEvitaTarefas: payload['mob_evita_tarefas'],
          );
          break;

        case 'V':
          await _apiService.submitCognition(
            childId: educandoId,
            cogEntry: payload['cog_entry'],
            cogAEntry: payload['cog_a_entry'],
            dificuldadeConcentracao: payload['dificuldade_concentracao'],
            cogBEntry: payload['cog_b_entry'],
            cogCEntry: payload['cog_c_entry'],
            leituraFluente: payload['leitura_fluente'],
          );
          break;

        case 'VI':
          await _apiService.submitCommunication(
            childId: educandoId,
            comEntry: payload['com_entry'],
            comAEntry: payload['com_a_entry'],
            dificuldadeExpressaoOral: payload['dificuldade_expressao_oral'],
            comBEntry: payload['com_b_entry'],
            comCEntry: payload['com_c_entry'],
            usaLinguagemAlternativa: payload['usa_linguagem_alternativa'],
            linguagemAlternativa: payload['linguagem_alternativa'],
          );
          break;

        case 'VII':
          await _apiService.submitAutonomy(
            childId: educandoId,
            autEntry: payload['aut_entry'],
            dificuldadeAutocuidado: payload['dificuldade_autocuidado'],
            autonomiaAlimentacao: payload['autonomia_alimentacao'],
            autocuidadoHigiene: payload['autocuidado_higiene'],
            usaApoioAutocuidado: payload['usa_apoio_autocuidado'],
            sinaisRegressao: payload['sinais_regressao'],
          );
          break;
      }

      debugPrint(
        '✅ Sincronizado secção $secaoCodigo para educando $educandoId',
      );
    } catch (e) {
      debugPrint('❌ Erro ao enviar respostas: $e');
      rethrow;
    }
  }

  Future<void> salvarMultiplasRespostas(
    String educandoId,
    Map<String, String> respostas,
  ) async {
    for (var entry in respostas.entries) {
      await salvarResposta(educandoId, entry.key, entry.value);
    }
  }

  Future<void> carregarRespostasSalvas(String educandoId) async {
    if (_secoes == null) return;

    _currentEducandoId = educandoId;
    final prefs = await SharedPreferences.getInstance();

    for (var secao in _secoes!) {
      for (var pergunta in secao.perguntas) {
        final key = '${_storageEducandoKey}${educandoId}_${pergunta.codigo}';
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
  }

  Future<Map<String, String>> getRespostasPorEducando(String educandoId) async {
    final prefs = await SharedPreferences.getInstance();
    final respostas = <String, String>{};
    final prefix = '${_storageEducandoKey}${educandoId}_';

    final keys = prefs.getKeys();
    for (var key in keys) {
      if (key.startsWith(prefix)) {
        final perguntaCodigo = key.substring(prefix.length);
        final respostaString = prefs.getString(key);
        if (respostaString != null) {
          try {
            final respostaData = json.decode(respostaString);
            respostas[perguntaCodigo] = respostaData['valor'];
          } catch (e) {
            respostas[perguntaCodigo] = respostaString;
          }
        }
      }
    }

    return respostas;
  }

  Future<void> resetarRespostasEducando(String educandoId) async {
    if (_secoes == null) return;

    for (var secao in _secoes!) {
      for (var pergunta in secao.perguntas) {
        pergunta.limparResposta();
      }
    }

    await _limparStorageEducando(educandoId);

    // Limpar fila de sincronização também
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_syncQueueKey);
  }

  void resetarTodasRespostas() {
    if (_secoes != null) {
      for (var secao in _secoes!) {
        for (var pergunta in secao.perguntas) {
          pergunta.limparResposta();
        }
      }
    }
    _currentEducandoId = null;
  }

  Future<void> _limparStorageEducando(String educandoId) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = '${_storageEducandoKey}${educandoId}_';
    final keys = prefs.getKeys();

    for (var key in keys) {
      if (key.startsWith(prefix)) {
        await prefs.remove(key);
      }
    }
  }

  // ============================================================
  // FINALIZAR TRIAGEM
  // ============================================================

  Future<void> finalizarTriagem(String childId, {String? observations}) async {
    try {
      // Sincronizar todas as respostas pendentes primeiro
      await _sincronizarBackend();

      // Finalizar no backend
      await _apiService.completeTriage(
        childId: childId,
        observations: observations,
      );

      debugPrint('✅ Triagem finalizada com sucesso!');
    } catch (e) {
      debugPrint('❌ Erro ao finalizar triagem: $e');
      rethrow;
    }
  }

  // ============================================================
  // ENVIAR SECÇÃO COMPLETA
  // ============================================================

  Future<void> enviarSecaoCompleta(String childId, String secaoCodigo) async {
    if (_secoes == null) return;

    final secao = buscarSecaoPorCodigo(secaoCodigo);
    if (secao == null) return;

    // Coletar todas as respostas da secão
    final payload = <String, dynamic>{};

    for (var pergunta in secao.perguntas) {
      if (pergunta.temResposta) {
        final apiCampo = _mapearPerguntaParaApi(pergunta.codigo);
        payload[apiCampo] =
            pergunta.respostaAberta ?? pergunta.respostaSelecionada;
      }
    }

    if (payload.isNotEmpty) {
      await _enviarRespostasParaBackend(
        childId,
        secaoCodigo,
        payload.entries
            .map((e) => {'perguntaCodigo': e.key, 'valor': e.value.toString()})
            .toList(),
      );
    }
  }

  // ============================================================
  // ESTATÍSTICAS
  // ============================================================

  Map<String, dynamic> getEstatisticas(String educandoId) {
    if (_secoes == null) return {};

    final estatisticas = <String, dynamic>{
      'totalPerguntas': 0,
      'respondidas': 0,
      'percentual': 0.0,
      'porSecao': <String, dynamic>{},
    };

    for (var secao in _secoes!) {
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

  // ============================================================
  // EXPORTAÇÃO
  // ============================================================

  String exportarRespostasParaTexto(String educandoNome) {
    if (_secoes == null) return '';

    final buffer = StringBuffer();
    buffer.writeln('=== TRIAGEM - $educandoNome ===');
    buffer.writeln('Data: ${DateTime.now().toLocal()}');
    buffer.writeln();

    for (var secao in _secoes!) {
      buffer.writeln('【 ${secao.nome} 】');
      buffer.writeln('─' * 40);

      for (var pergunta in secao.perguntas) {
        buffer.writeln('${pergunta.codigo}: ${pergunta.questao}');
        buffer.writeln(
          'Resposta: ${pergunta.respostaExibida.isEmpty ? "—" : pergunta.respostaExibida}',
        );
        buffer.writeln();
      }
      buffer.writeln();
    }

    buffer.writeln('=' * 50);
    buffer.writeln(
      'Total respondidas: ${getEstatisticas(_currentEducandoId ?? '')['respondidas']}',
    );

    return buffer.toString();
  }

  // ============================================================
  // LIMPEZA
  // ============================================================

  Future<void> dispose() async {
    // Sincronizar antes de fechar
    await _sincronizarBackend();
  }
}
