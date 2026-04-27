import 'package:flutter/material.dart';

// ============================================================
// ENUMS
// ============================================================

enum TipoPergunta {
  gateway, // Pergunta de entrada / controlo de visibilidade
  conditional, // Pergunta visível apenas quando condição satisfeita
  register, // Campo de texto livre / descritivo
}

enum Severidade {
  none, // Sem sinalização
  attention, // ATENÇÃO - acompanhamento
  critical, // CRÍTICO - encaminhamento imediato
  register, // REGISTO - apenas registo de apoio
}

enum CategoriaStatus { completa, emProgresso, naoIniciado }

// ============================================================
// CLASSE: OpcaoResposta
// ============================================================

class OpcaoResposta {
  final String valor;
  final bool sinaliza;
  final Severidade severidade;
  final int ordem;
  final String? proximaPergunta;
  final String? proximaSubSecao;
  final String? proximaAcao;
  final bool fimDaSessao;

  OpcaoResposta({
    required this.valor,
    this.sinaliza = false,
    this.severidade = Severidade.none,
    required this.ordem,
    this.proximaPergunta,
    this.proximaSubSecao,
    this.proximaAcao,
    this.fimDaSessao = false,
  });

  factory OpcaoResposta.fromJson(Map<String, dynamic> json) {
    return OpcaoResposta(
      valor: json['valor'] ?? '',
      sinaliza: json['sinaliza'] ?? false,
      severidade: Severidade.values.firstWhere(
        (e) => e.name == (json['severidade'] ?? 'none'),
        orElse: () => Severidade.none,
      ),
      ordem: json['ordem'] ?? 0,
      proximaPergunta: json['proximaPergunta'],
      proximaSubSecao: json['proximaSubSecao'],
      proximaAcao: json['proximaAcao'],
      fimDaSessao: json['fimDaSessao'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'valor': valor,
      'sinaliza': sinaliza,
      'severidade': severidade.name,
      'ordem': ordem,
      'proximaPergunta': proximaPergunta,
      'proximaSubSecao': proximaSubSecao,
      'proximaAcao': proximaAcao,
      'fimDaSessao': fimDaSessao,
    };
  }
}

// ============================================================
// CLASSE: PerguntaTriagem
// ============================================================

class PerguntaTriagem {
  final String codigo;
  final String questao;
  final TipoPergunta tipo;
  final String codigoBackend;
  final String? visivelSe;
  final List<OpcaoResposta> opcoes;
  final String estrategiaPedagogica;
  final String planoFamiliar;
  final String recomendacaoEspecialista;
  final bool notificacaoObrigatoria;

  // Estado local da resposta (mutável)
  String? respostaSelecionada;
  String? respostaAberta;
  DateTime? ultimaAtualizacao;

  PerguntaTriagem({
    required this.codigo,
    required this.questao,
    required this.tipo,
    required this.codigoBackend,
    this.visivelSe,
    required this.opcoes,
    required this.estrategiaPedagogica,
    required this.planoFamiliar,
    required this.recomendacaoEspecialista,
    this.notificacaoObrigatoria = false,
    this.respostaSelecionada,
    this.respostaAberta,
    this.ultimaAtualizacao,
  });

  factory PerguntaTriagem.fromJson(Map<String, dynamic> json) {
    return PerguntaTriagem(
      codigo: json['codigo'] ?? '',
      questao: json['questao'] ?? '',
      tipo: TipoPergunta.values.firstWhere(
        (e) => e.name == (json['tipo'] ?? 'conditional'),
        orElse: () => TipoPergunta.conditional,
      ),
      codigoBackend: json['codigoBackend'] ?? '',
      visivelSe: json['visivelSe'],
      opcoes:
          (json['opcoes'] as List?)
              ?.map((o) => OpcaoResposta.fromJson(o))
              .toList() ??
          [],
      estrategiaPedagogica: json['estrategiaPedagogica'] ?? '',
      planoFamiliar: json['planoFamiliar'] ?? '',
      recomendacaoEspecialista: json['recomendacaoEspecialista'] ?? '',
      notificacaoObrigatoria: json['notificacaoObrigatoria'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codigo': codigo,
      'questao': questao,
      'tipo': tipo.name,
      'codigoBackend': codigoBackend,
      'visivelSe': visivelSe,
      'opcoes': opcoes.map((o) => o.toJson()).toList(),
      'estrategiaPedagogica': estrategiaPedagogica,
      'planoFamiliar': planoFamiliar,
      'recomendacaoEspecialista': recomendacaoEspecialista,
      'notificacaoObrigatoria': notificacaoObrigatoria,
      'respostaSelecionada': respostaSelecionada,
      'respostaAberta': respostaAberta,
      'ultimaAtualizacao': ultimaAtualizacao?.toIso8601String(),
    };
  }

  bool get temResposta =>
      (respostaSelecionada != null && respostaSelecionada!.isNotEmpty) ||
      (respostaAberta != null && respostaAberta!.isNotEmpty);

  String get respostaExibida {
    if (respostaSelecionada != null &&
        respostaSelecionada != 'resposta_aberta') {
      return respostaSelecionada!;
    }
    if (respostaAberta != null && respostaAberta!.isNotEmpty) {
      return respostaAberta!;
    }
    return '';
  }

  void limparResposta() {
    respostaSelecionada = null;
    respostaAberta = null;
    ultimaAtualizacao = null;
  }

  void setResposta(String valor, {String? respostaAbertaValor}) {
    respostaSelecionada = valor;
    if (respostaAbertaValor != null) {
      respostaAberta = respostaAbertaValor;
    }
    ultimaAtualizacao = DateTime.now();
  }
}

// ============================================================
// CLASSE: SecaoTriagem
// ============================================================

class SecaoTriagem {
  final String codigo;
  final String nome;
  final int ordem;
  final List<PerguntaTriagem> perguntas;

  SecaoTriagem({
    required this.codigo,
    required this.nome,
    required this.ordem,
    required this.perguntas,
  });

  factory SecaoTriagem.fromJson(Map<String, dynamic> json) {
    return SecaoTriagem(
      codigo: json['codigo'] ?? '',
      nome: json['nome'] ?? '',
      ordem: json['ordem'] ?? 0,
      perguntas:
          (json['perguntas'] as List?)
              ?.map((p) => PerguntaTriagem.fromJson(p))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codigo': codigo,
      'nome': nome,
      'ordem': ordem,
      'perguntas': perguntas.map((p) => p.toJson()).toList(),
    };
  }

  int get totalPerguntas => perguntas.length;

  int get perguntasRespondidas => perguntas.where((p) => p.temResposta).length;

  double get percentualConcluido =>
      totalPerguntas > 0 ? perguntasRespondidas / totalPerguntas : 0.0;

  CategoriaStatus get status {
    if (percentualConcluido == 1.0) return CategoriaStatus.completa;
    if (percentualConcluido > 0) return CategoriaStatus.emProgresso;
    return CategoriaStatus.naoIniciado;
  }

  void recalcularProgresso() {
    // Método para forçar recálculo
  }
}

// ============================================================
// CLASSE: TriagemCompleta
// ============================================================

class TriagemCompleta {
  final String id;
  final String educandoId;
  final String educandoNome;
  final List<SecaoTriagem> secoes;
  final DateTime dataInicio;
  DateTime? dataConclusao;
  bool isCompleted;

  TriagemCompleta({
    required this.id,
    required this.educandoId,
    required this.educandoNome,
    required this.secoes,
    required this.dataInicio,
    this.dataConclusao,
    this.isCompleted = false,
  });

  int get totalSecoes => secoes.length;

  int get secoesConcluidas =>
      secoes.where((s) => s.status == CategoriaStatus.completa).length;

  double get progressoGeral =>
      totalSecoes > 0 ? secoesConcluidas / totalSecoes : 0.0;

  int get totalPerguntasRespondidas =>
      secoes.fold(0, (sum, s) => sum + s.perguntasRespondidas);

  int get totalPerguntas => secoes.fold(0, (sum, s) => sum + s.totalPerguntas);

  void verificarConclusao() {
    if (secoesConcluidas == totalSecoes && !isCompleted) {
      isCompleted = true;
      dataConclusao = DateTime.now();
    }
  }

  Map<String, Map<String, dynamic>> toApiPayload() {
    final payload = <String, Map<String, dynamic>>{};

    for (var secao in secoes) {
      final secaoPayload = <String, dynamic>{};
      for (var pergunta in secao.perguntas) {
        if (pergunta.temResposta) {
          secaoPayload[pergunta.codigoBackend] = pergunta.respostaExibida;
        }
      }
      if (secaoPayload.isNotEmpty) {
        payload[_mapearSecaoParaApi(secao.codigo)] = secaoPayload;
      }
    }

    return payload;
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
}

// ============================================================
// CLASSE: TriagemCategoria (para o card inicial)
// ============================================================

class TriagemCategoria {
  final String nome;
  final String icone;
  CategoriaStatus status;
  int questoesRespondidas;
  final int totalQuestoes;
  final String ultimaAtualizacao;

  TriagemCategoria({
    required this.nome,
    required this.icone,
    required this.status,
    required this.questoesRespondidas,
    required this.totalQuestoes,
    required this.ultimaAtualizacao,
  });

  double get progresso =>
      totalQuestoes > 0 ? questoesRespondidas / totalQuestoes : 0.0;
}
