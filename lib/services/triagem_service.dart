import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uno/models/triagem_models.dart';

class TriagemService {
  static const String _perguntasPath = 'assets/data/perguntas_triagem.json';
  static const String _storageKey = 'triagem_respostas';
  static const String _storageEducandoKey = 'triagem_educando_';

  List<SecaoTriagem>? _secoes;
  String? _currentEducandoId;
  Map<String, dynamic>? _respostasCache;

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
  // SALVAR RESPOSTAS (Localmente)
  // ============================================================

  Future<void> salvarResposta(
    String educandoId,
    String perguntaCodigo,
    String valor, {
    String? respostaAberta,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '${_storageEducandoKey}${educandoId}_$perguntaCodigo';

    final respostaData = {
      'valor': valor,
      'respostaAberta': respostaAberta,
      'data': DateTime.now().toIso8601String(),
    };

    await prefs.setString(key, json.encode(respostaData));

    // Atualizar cache
    if (_currentEducandoId == educandoId) {
      final pergunta = buscarPergunta(perguntaCodigo);
      if (pergunta != null) {
        pergunta.setResposta(valor, respostaAbertaValor: respostaAberta);
      }
    }
  }

  Future<void> salvarMultiplasRespostas(
    String educandoId,
    Map<String, String> respostas,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    for (var entry in respostas.entries) {
      final key = '${_storageEducandoKey}${educandoId}_${entry.key}';
      final respostaData = {
        'valor': entry.value,
        'data': DateTime.now().toIso8601String(),
      };
      await prefs.setString(key, json.encode(respostaData));
    }

    // Atualizar cache se for o educando atual
    if (_currentEducandoId == educandoId) {
      await carregarRespostasSalvas(educandoId);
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
          } catch (e) {}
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

  void resetarRespostasEducando(String educandoId) {
    if (_secoes == null) return;

    for (var secao in _secoes!) {
      for (var pergunta in secao.perguntas) {
        pergunta.limparResposta();
      }
    }

    _limparStorageEducando(educandoId);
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
  // EXPORTAÇÃO (Preparado para implementar)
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
}
