import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class RelatoriosScreen extends StatefulWidget {
  const RelatoriosScreen({super.key});

  @override
  State<RelatoriosScreen> createState() => _RelatoriosScreenState();
}

class _RelatoriosScreenState extends State<RelatoriosScreen> {
  final ApiService _apiService = ApiService();

  List<EducandoRelatorio> _educandos = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _carregarEducandos();
  }

  Future<void> _carregarEducandos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.getMyChildren();

      if (response.containsKey('data')) {
        final List<dynamic> childrenData = response['data'];
        final List<EducandoRelatorio> educandos = [];

        for (var child in childrenData) {
          final person = child['person'] ?? {};
          final childId = child['id'];
          var triagens = child['triages'] ?? [];

          String? escolaNome;
          String? classeNome;
          List<dynamic> sinalizacoes = [];
          List<dynamic> sinalizacoesManuais = [];

          // Buscar detalhes completos da criança individualmente
          if (childId != null) {
            try {
              final childDetails = await _apiService.getChildDetails(childId);
              debugPrint('📡 Detalhes da criança $childId: $childDetails');

              if (childDetails.containsKey('data')) {
                final details = childDetails['data'];
                escolaNome =
                    _extrairNomeEscola(details) ?? _extrairNomeEscola(child);
                classeNome =
                    _extrairNomeClasse(details) ?? _extrairNomeClasse(child);
                triagens = _asList(details['triages'], fallback: triagens);
                sinalizacoes = _asList(
                  details['signalizations'],
                  fallback: sinalizacoes,
                );
                sinalizacoesManuais = _asList(
                  details['manual_signalizations'],
                  fallback: sinalizacoesManuais,
                );
              }
            } catch (e) {
              debugPrint('❌ Erro ao buscar detalhes da criança $childId: $e');
              // Fallback para os dados do listar
              escolaNome = _extrairNomeEscola(child);
              classeNome = _extrairNomeClasse(child);
            }

            sinalizacoesManuais = _asList(
              child['manual_signalizations'],
              fallback: sinalizacoesManuais,
            );
          }

          final resumo = _montarResumoRelatorio(
            triagens: triagens,
            sinalizacoes: sinalizacoes,
            sinalizacoesManuais: sinalizacoesManuais,
          );

          educandos.add(
            EducandoRelatorio(
              id: childId ?? '',
              nome: person['full_name'] ?? 'Sem nome',
              ultimaAtualizacao: _formatarDataAtualizacao(child['updated_at']),
              dataNascimento: person['date_of_birth'],
              genero: person['gender'],
              escola: escolaNome ?? 'Não informada',
              classe: classeNome ?? 'Não informada',
              triagens: triagens,
              secoes: resumo.secoes,
              totalSinalizacoes: resumo.totalSinalizacoes,
              secoesComAlerta: resumo.secoesComAlerta,
              encaminhamentos: resumo.encaminhamentos,
              totalSecoesAvaliadas: resumo.totalSecoesAvaliadas,
            ),
          );
        }

        setState(() {
          _educandos = educandos;
          _isLoading = false;
        });

        // Log para debug
        for (var e in educandos) {
          debugPrint(
            '📚 Educando: ${e.nome}, Escola: ${e.escola}, Classe: ${e.classe}',
          );
        }
      } else {
        setState(() {
          _educandos = [];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = _getErrorMessage(e);
        _isLoading = false;
      });
    }
  }

  String? _extrairNomeEscola(dynamic data) {
    final map = _asMap(data);
    if (map == null) return null;

    return _extractNameFromAny([
      map['entity'],
      map['school'],
      map['institution'],
      map['education_entity'],
      map['entity_name'],
      map['school_name'],
      map['institution_name'],
      map['education_entity_name'],
      map['schoolName'],
      map['entityName'],
    ]);
  }

  String? _extrairNomeClasse(dynamic data) {
    final map = _asMap(data);
    if (map == null) return null;

    return _extractNameFromAny([
      map['grade'],
      map['class'],
      map['classroom'],
      map['classe'],
      map['grade_name'],
      map['class_name'],
      map['classe_nome'],
      map['gradeLevel'],
      map['grade_level'],
    ]);
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  List<dynamic> _asList(dynamic value, {List<dynamic> fallback = const []}) {
    if (value is List) return value;
    if (value is Map && value['data'] is List) return value['data'];
    if (value is Map && value['triages'] is List) return value['triages'];
    return fallback;
  }

  RelatorioResumo _montarResumoRelatorio({
    required List<dynamic> triagens,
    required List<dynamic> sinalizacoes,
    required List<dynamic> sinalizacoesManuais,
  }) {
    final secoes = _secaoDefs.map((def) {
      final data = _secaoMaisRecente(triagens, def.backendKey) ?? {};

      final respondidas = def.campos.where((campo) {
        final value = data[campo];
        return value != null && value.toString().trim().isNotEmpty;
      }).length;

      return SecaoRelatorio(
        titulo: def.titulo,
        icon: def.icon,
        respondidas: respondidas,
        total: def.campos.length,
        temAlerta: _secaoTemAlerta(data),
      );
    }).toList();

    final sinalizacoesCombinadas = [...sinalizacoes, ...sinalizacoesManuais];
    final totalSinalizacoes = sinalizacoesCombinadas.length;
    final secoesComAlerta = secoes.where((secao) => secao.temAlerta).length;
    final encaminhamentos = sinalizacoesCombinadas.where((item) {
      final map = _asMap(item);
      if (map == null) return false;
      final severity = map['severity'] ?? map['concern_level'];
      return ['critical', 'urgent', 'high'].contains(severity?.toString());
    }).length;

    return RelatorioResumo(
      secoes: secoes,
      totalSinalizacoes: totalSinalizacoes,
      secoesComAlerta: secoesComAlerta,
      encaminhamentos: encaminhamentos,
      totalSecoesAvaliadas: secoes
          .where((secao) => secao.respondidas > 0)
          .length,
    );
  }

  Map<String, dynamic>? _secaoMaisRecente(
    List<dynamic> triagens,
    String backendKey,
  ) {
    final maps = triagens
        .map(_asMap)
        .whereType<Map<String, dynamic>>()
        .toList();
    if (maps.isEmpty) return null;

    maps.sort((a, b) {
      final aDate = _parseDate(a['updated_at'] ?? a['created_at']);
      final bDate = _parseDate(b['updated_at'] ?? b['created_at']);
      return bDate.compareTo(aDate);
    });

    for (final triage in maps) {
      final section = _extrairSecaoDoBackend(triage, backendKey);
      if (section == null || section.isEmpty) continue;

      final hasData = section.values.any(
        (value) => value != null && value.toString().trim().isNotEmpty,
      );
      if (hasData) return section;
    }

    return null;
  }

  Map<String, dynamic>? _extrairSecaoDoBackend(
    Map<String, dynamic> triage,
    String backendKey,
  ) {
    final directSection = _asMap(triage[backendKey]);
    if (directSection != null) return directSection;

    final wgss = _asMap(triage['wgss_screening']);
    if (wgss == null) return null;

    final nestedSection = _asMap(wgss[backendKey]);
    if (nestedSection != null) return nestedSection;

    for (final alias in _aliasesDeSecaoNoBackend[backendKey] ?? const []) {
      final aliasSection = _asMap(wgss[alias]);
      if (aliasSection != null) return aliasSection;
    }

    final fields = _camposPorSecaoBackend[backendKey];
    if (fields != null && fields.any((field) => wgss.containsKey(field))) {
      return wgss;
    }

    return null;
  }

  DateTime _parseDate(dynamic value) {
    return DateTime.tryParse(value?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  bool _secaoTemAlerta(Map<String, dynamic> data) {
    const valoresAlerta = {
      'Alguma dificuldade',
      'Muita dificuldade',
      'Não consegue',
      'Não consegue de forma alguma',
      'Frequentemente',
      'Sempre',
      'Sim',
      'Sim, claramente',
      'Sim, frequentemente',
      'Sim, às vezes',
      '2-Muita',
      '3-Intensa perturbação',
      '3-Isola-se completamente',
      '3-Não percebe',
    };

    return data.values.any(
      (value) => valoresAlerta.contains(value?.toString()),
    );
  }

  String? _extractNameFromAny(List<dynamic> values) {
    for (final value in values) {
      final name = _extractName(value);
      if (name != null) return name;
    }
    return null;
  }

  String? _extractName(dynamic value) {
    if (value == null) return null;

    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final map = _asMap(value);
    if (map == null) return null;

    return _extractNameFromAny([
      map['name'],
      map['nome'],
      map['title'],
      map['label'],
      map['full_name'],
      map['entity'],
      map['school'],
      map['institution'],
      map['education_entity'],
    ]);
  }

  String _formatarDataAtualizacao(String? dateTimeString) {
    if (dateTimeString == null) return 'nunca';

    try {
      final dateTime = DateTime.parse(dateTimeString);
      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inDays > 0) {
        return 'há ${difference.inDays} dia(s)';
      } else if (difference.inHours > 0) {
        return 'há ${difference.inHours} hora(s)';
      } else if (difference.inMinutes > 0) {
        return 'há ${difference.inMinutes} minuto(s)';
      } else {
        return 'agora mesmo';
      }
    } catch (e) {
      return 'nunca';
    }
  }

  String _getErrorMessage(dynamic error) {
    if (error is ApiException) {
      return error.message;
    } else if (error is TokenExpiredException) {
      return 'Sessão expirada. Faça login novamente.';
    }
    return 'Erro ao carregar educandos. Tente novamente.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Relatórios',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1F294E),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Selecione o educando para visualizar o relatório',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1F294E)),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _carregarEducandos,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F294E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Tentar novamente',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_educandos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_outline, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Nenhum educando cadastrado',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Adicione um educando para ver os relatórios',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregarEducandos,
      color: const Color(0xFF1F294E),
      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        itemCount: _educandos.length,
        itemBuilder: (context, index) {
          return _buildEducandoCard(_educandos[index]);
        },
      ),
    );
  }

  Widget _buildEducandoCard(EducandoRelatorio educando) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RelatorioDetalheScreen(educando: educando),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color.fromARGB(150, 255, 244, 220),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color.fromARGB(
              222,
              182,
              181,
              181,
            ).withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.2),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Image.asset(
                    Localfiles.perfil,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.person,
                      size: 30,
                      color: Color.fromARGB(255, 31, 42, 68),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      educando.nome,
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F294E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Última atualização: ${educando.ultimaAtualizacao}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (educando.escola != null &&
                        educando.escola != 'Não informada')
                      Text(
                        '${educando.escola} • ${educando.classe}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.grey[500],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MODELO DE DADOS
// ============================================================

const List<SecaoRelatorioDef> _secaoDefs = [
  SecaoRelatorioDef(
    codigo: 'I',
    titulo: 'Histórico Escolar',
    backendKey: 'school_history',
    icon: Localfiles.his,
    campos: [
      'has_regular_attendance',
      'has_grade_retention',
      'frequentou_escola_anterior',
      'home_language',
      'distance_home_school',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'II',
    titulo: 'Visão',
    backendKey: 'vision',
    icon: Localfiles.eye2,
    campos: [
      'dificuldade_geral',
      'usa_auxilio',
      'tipo_auxilio_visual',
      'identifica_expressoes_faciais',
      'interpreta_simbolos_escolares',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'III',
    titulo: 'Audição',
    backendKey: 'hearing',
    icon: Localfiles.ear,
    campos: [
      'dificuldade',
      'usa_aparelho',
      'leitura_labial',
      'repeticao_para_compreender',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'IV',
    titulo: 'Mobilidade e Motricidade',
    backendKey: 'mobility',
    icon: Localfiles.mob,
    campos: [
      'mob_entry',
      'dificuldade_escadas',
      'usa_dispositivo',
      'motricidade_fina',
      'mob_evita_tarefas',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'V',
    titulo: 'Avaliação Cognitiva e Funcional',
    backendKey: 'cognition',
    icon: Localfiles.av,
    campos: [
      'cog_entry',
      'cog_a_entry',
      'dificuldade_concentracao',
      'cog_b_entry',
      'cog_c_entry',
      'leitura_fluente',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'VI',
    titulo: 'Comunicação e Linguagem',
    backendKey: 'communication',
    icon: Localfiles.com,
    campos: [
      'com_entry',
      'com_a_entry',
      'dificuldade_expressao_oral',
      'com_b_entry',
      'com_c_entry',
      'usa_linguagem_alternativa',
      'linguagem_alternativa',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'VII',
    titulo: 'Autonomia Funcional',
    backendKey: 'autonomy',
    icon: Localfiles.auto,
    campos: [
      'aut_entry',
      'dificuldade_autocuidado',
      'autonomia_alimentacao',
      'autocuidado_higiene',
      'usa_apoio_autocuidado',
      'sinais_regressao',
    ],
  ),
  SecaoRelatorioDef(
    codigo: 'VIII',
    titulo: 'Saúde Mental',
    backendKey: 'mental_health',
    icon: Localfiles.sm,
    campos: [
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
    ],
  ),
];

const Map<String, List<String>> _aliasesDeSecaoNoBackend = {
  'vision': ['visual', 'visao', 'vision_screening'],
  'hearing': ['audicao', 'hearing_screening'],
  'mobility': ['mobilidade', 'mobility_screening'],
  'cognition': ['cognicao', 'cognition_screening'],
  'communication': ['comunicacao', 'communication_screening'],
  'autonomy': ['autonomia', 'autonomy_screening'],
  'mental_health': ['saude_mental', 'mental_health_screening'],
};

const Map<String, List<String>> _camposPorSecaoBackend = {
  'school_history': [
    'has_regular_attendance',
    'has_grade_retention',
    'frequentou_escola_anterior',
    'home_language',
    'distance_home_school',
  ],
  'vision': [
    'dificuldade_geral',
    'usa_auxilio',
    'tipo_auxilio_visual',
    'identifica_expressoes_faciais',
    'interpreta_simbolos_escolares',
  ],
  'hearing': [
    'dificuldade',
    'usa_aparelho',
    'leitura_labial',
    'repeticao_para_compreender',
  ],
  'mobility': [
    'mob_entry',
    'dificuldade_escadas',
    'usa_dispositivo',
    'motricidade_fina',
    'mob_evita_tarefas',
  ],
  'cognition': [
    'cog_entry',
    'cog_a_entry',
    'dificuldade_concentracao',
    'cog_b_entry',
    'cog_c_entry',
    'leitura_fluente',
  ],
  'communication': [
    'com_entry',
    'com_a_entry',
    'dificuldade_expressao_oral',
    'com_b_entry',
    'com_c_entry',
    'usa_linguagem_alternativa',
    'linguagem_alternativa',
  ],
  'autonomy': [
    'aut_entry',
    'dificuldade_autocuidado',
    'autonomia_alimentacao',
    'autocuidado_higiene',
    'usa_apoio_autocuidado',
    'sinais_regressao',
  ],
  'mental_health': [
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
  ],
};

class SecaoRelatorioDef {
  final String codigo;
  final String titulo;
  final String backendKey;
  final String icon;
  final List<String> campos;

  const SecaoRelatorioDef({
    required this.codigo,
    required this.titulo,
    required this.backendKey,
    required this.icon,
    required this.campos,
  });
}

class RelatorioResumo {
  final List<SecaoRelatorio> secoes;
  final int totalSinalizacoes;
  final int secoesComAlerta;
  final int encaminhamentos;
  final int totalSecoesAvaliadas;

  const RelatorioResumo({
    required this.secoes,
    required this.totalSinalizacoes,
    required this.secoesComAlerta,
    required this.encaminhamentos,
    required this.totalSecoesAvaliadas,
  });
}

class SecaoRelatorio {
  final String titulo;
  final String icon;
  final int respondidas;
  final int total;
  final bool temAlerta;

  const SecaoRelatorio({
    required this.titulo,
    required this.icon,
    required this.respondidas,
    required this.total,
    required this.temAlerta,
  });
}

class EducandoRelatorio {
  final String id;
  final String nome;
  final String ultimaAtualizacao;
  final String? dataNascimento;
  final String? genero;
  final String? escola;
  final String? classe;
  final List<dynamic> triagens;
  final List<SecaoRelatorio> secoes;
  final int totalSinalizacoes;
  final int secoesComAlerta;
  final int encaminhamentos;
  final int totalSecoesAvaliadas;

  EducandoRelatorio({
    required this.id,
    required this.nome,
    required this.ultimaAtualizacao,
    this.dataNascimento,
    this.genero,
    this.escola,
    this.classe,
    this.triagens = const [],
    this.secoes = const [],
    this.totalSinalizacoes = 0,
    this.secoesComAlerta = 0,
    this.encaminhamentos = 0,
    this.totalSecoesAvaliadas = 0,
  });

  String get idade {
    if (dataNascimento == null) return 'Não informada';
    try {
      final nascimento = DateTime.parse(dataNascimento!);
      final hoje = DateTime.now();
      int idade = hoje.year - nascimento.year;
      if (hoje.month < nascimento.month ||
          (hoje.month == nascimento.month && hoje.day < nascimento.day)) {
        idade--;
      }
      return '$idade anos';
    } catch (e) {
      return 'Não informada';
    }
  }

  String get generoTexto {
    switch (genero) {
      case 'Male':
        return 'Masculino';
      case 'Female':
        return 'Feminino';
      default:
        return 'Não informado';
    }
  }

  String get dataNascimentoFormatada {
    if (dataNascimento == null) return 'Não informada';
    try {
      final date = DateTime.parse(dataNascimento!);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return 'Não informada';
    }
  }

  bool get temTriagemCompleta {
    return triagens.any((t) => t['is_complete'] == true);
  }

  String get statusTriagem {
    final temCamposPreenchidos = secoes.any((secao) => secao.respondidas > 0);
    final todasSecoesPreenchidas =
        secoes.isNotEmpty &&
        secoes.every((secao) => secao.respondidas >= secao.total);

    if (temTriagemCompleta || todasSecoesPreenchidas) {
      return 'Concluída';
    } else if (triagens.isNotEmpty || temCamposPreenchidos) {
      return 'Em progresso';
    }
    return 'Não iniciada';
  }
}
// ============================================================
// TELA DE DETALHE DO RELATÓRIO
// ============================================================

class RelatorioDetalheScreen extends StatelessWidget {
  final EducandoRelatorio educando;

  const RelatorioDetalheScreen({super.key, required this.educando});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 251, 247, 239),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Detalhes do Relatório',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PLASIR - RELATÓRIO DE TRIAGEM UNIVERSAL',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: Colors.grey[600],
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Devolutiva de Triagem',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F294E),
              ),
            ),
            const SizedBox(height: 20),

            // CONTAINER 1 - INFORMAÇÕES DO ALUNO
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 245, 240, 230),
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aluno(A)',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F294E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    educando.nome,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1F294E),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          educando.idade,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          educando.generoTexto,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Nas. ${educando.dataNascimentoFormatada}',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Escola',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F294E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    educando.escola ?? 'Não informada',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Text(
                        'Classe: ',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                      Text(
                        educando.classe ?? 'Não informada',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'Triagem',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F294E),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Text(
                        'Status:',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(
                            educando.statusTriagem,
                          ).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          educando.statusTriagem,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _getStatusColor(educando.statusTriagem),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Text(
                        'Última atualização:',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        educando.ultimaAtualizacao,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildResumoCard(
              cor: Colors.red,
              valor: educando.totalSinalizacoes.toString(),
              titulo: 'Sinalizações',
              subtitulo: 'itens sinalizados',
            ),

            const SizedBox(height: 16),

            _buildResumoCard(
              cor: Colors.orange,
              valor: educando.secoesComAlerta.toString(),
              titulo: 'Secções com alerta',
              subtitulo:
                  '${educando.totalSecoesAvaliadas} de ${educando.secoes.length} avaliadas',
            ),

            const SizedBox(height: 16),

            _buildResumoCard(
              cor: Colors.blue,
              valor: educando.encaminhamentos.toString(),
              titulo: 'Encaminhamentos',
              subtitulo: 'recomendados',
            ),

            const SizedBox(height: 32),

            // NOVO TÍTULO - RESULTADOS POR SEÇÃO
            Text(
              'Resultados por Secção',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F294E),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Desempenho detalhado por domínio funcional',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 20),

            ...educando.secoes.map(
              (secao) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildSecaoLinha(
                  icon: secao.icon,
                  titulo: secao.titulo,
                  questoes:
                      '${secao.respondidas}/${secao.total} campos preenchidos',
                  cor: secao.temAlerta ? const Color(0xFFE6993B) : Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResumoCard({
    required Color cor,
    required String valor,
    required String titulo,
    required String subtitulo,
  }) {
    return IntrinsicHeight(
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 245, 240, 230),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: cor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                valor,
                style: GoogleFonts.poppins(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: cor,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      titulo,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F294E),
                      ),
                    ),
                    Text(
                      subtitulo,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSecaoLinha({
    required String icon,
    required String titulo,
    required String questoes,
    required Color cor,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 245, 240, 230),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color.fromARGB(155, 158, 158, 158),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Ícone
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: Image.asset(
                icon,
                width: 22,
                height: 22,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.folder_outlined,
                  size: 20,
                  color: const Color(0xFF1F294E),
                ),
              ),
            ),
          ),
          // Título e questões
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F294E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  questoes,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Bolinha laranja e seta para baixo
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: Colors.grey[600],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Concluída':
        return Colors.green;
      case 'Em progresso':
        return const Color(0xFF5E54A4);
      default:
        return Colors.grey;
    }
  }
}
