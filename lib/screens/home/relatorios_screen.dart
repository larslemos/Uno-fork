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

          String? escolaNome;
          String? classeNome;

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
              }
            } catch (e) {
              debugPrint('❌ Erro ao buscar detalhes da criança $childId: $e');
              // Fallback para os dados do listar
              escolaNome = _extrairNomeEscola(child);
              classeNome = _extrairNomeClasse(child);
            }
          }

          educandos.add(
            EducandoRelatorio(
              id: childId ?? '',
              nome: person['full_name'] ?? 'Sem nome',
              ultimaAtualizacao: _formatarDataAtualizacao(child['updated_at']),
              dataNascimento: person['date_of_birth'],
              genero: person['gender'],
              escola: escolaNome ?? 'Não informada',
              classe: classeNome ?? 'Não informada',
              triagens: child['triages'] ?? [],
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
            color: const Color.fromARGB(222, 182, 181, 181).withOpacity(0.5),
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
                  border: Border.all(color: Colors.orange.withOpacity(0.2)),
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

class EducandoRelatorio {
  final String id;
  final String nome;
  final String ultimaAtualizacao;
  final String? dataNascimento;
  final String? genero;
  final String? escola;
  final String? classe;
  final List<dynamic> triagens;

  EducandoRelatorio({
    required this.id,
    required this.nome,
    required this.ultimaAtualizacao,
    this.dataNascimento,
    this.genero,
    this.escola,
    this.classe,
    this.triagens = const [],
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
    if (temTriagemCompleta) {
      return 'Concluída';
    } else if (triagens.isNotEmpty) {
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
                          ).withOpacity(0.1),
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

            // CONTAINER 2 - SINALIZAÇÕES (Borda Vermelha)
            IntrinsicHeight(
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
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          bottomLeft: Radius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        '10',
                        style: GoogleFonts.poppins(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: Colors.red,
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
                              'Sinalizações',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1F294E),
                              ),
                            ),
                            Text(
                              'itens sinalizados',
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
            ),

            const SizedBox(height: 16),

            // CONTAINER 3 - SECÇÕES COM ALERTA (Borda Laranja)
            IntrinsicHeight(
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
                      decoration: const BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          bottomLeft: Radius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        '4',
                        style: GoogleFonts.poppins(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: Colors.orange,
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
                              'Secções com alerta',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1F294E),
                              ),
                            ),
                            Text(
                              '4 de 8 avaliados',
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
            ),

            const SizedBox(height: 16),

            // CONTAINER 4 - ENCAMINHAMENTOS (Borda Azul)
            IntrinsicHeight(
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
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          bottomLeft: Radius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        '4',
                        style: GoogleFonts.poppins(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: Colors.blue,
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
                              'Encaminhamentos',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1F294E),
                              ),
                            ),
                            Text(
                              'recomendados',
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

            // LISTA DAS 8 SEÇÕES (UMA EM CADA LINHA)
            _buildSecaoLinha(
              icon: Localfiles.his,
              titulo: 'Histórico Escolar',
              questoes: '10/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.eye2,
              titulo: 'Visão',
              questoes: '8/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.ear,
              titulo: 'Audição',
              questoes: '10/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.com,
              titulo: 'Comunicação e Linguagem',
              questoes: '7/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.av,
              titulo: 'Avaliação Cognitiva e Funcional',
              questoes: '9/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.mob,
              titulo: 'Mobilidade e Motricidade',
              questoes: '10/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.auto,
              titulo: 'Autonomia Funcional',
              questoes: '6/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
            const SizedBox(height: 12),
            _buildSecaoLinha(
              icon: Localfiles.sm,
              titulo: 'Saúde Mental',
              questoes: '8/10 questões respondidas',
              cor: const Color(0xFFE6993B),
            ),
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
