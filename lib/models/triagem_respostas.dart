// lib/screens/triagem/visualizar_respostas_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/triagem_models.dart';
import '../../services/triagem_service.dart';

class VisualizarRespostasScreen extends StatefulWidget {
  final String educandoNome;
  final String educandoId;

  const VisualizarRespostasScreen({
    super.key,
    required this.educandoNome,
    required this.educandoId,
  });

  @override
  State<VisualizarRespostasScreen> createState() =>
      _VisualizarRespostasScreenState();
}

class _VisualizarRespostasScreenState extends State<VisualizarRespostasScreen> {
  final TriagemService _triagemService = TriagemService();

  List<SecaoTriagem> _secoes = [];
  List<PerguntaTriagem> _todasPerguntas = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  String _filtro = 'todas'; // todas, respondidas, nao_respondidas
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    try {
      final secoes = await _triagemService.carregarPerguntas();
      setState(() {
        _secoes = secoes;
        _atualizarListaPerguntas();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Erro ao carregar: $e');
    }
  }

  void _atualizarListaPerguntas() {
    final todas = <PerguntaTriagem>[];
    for (var secao in _secoes) {
      for (var pergunta in secao.perguntas) {
        todas.add(pergunta);
      }
    }

    var filtradas = todas;

    // Filtrar por status
    if (_filtro == 'respondidas') {
      filtradas = filtradas.where((p) => p.temResposta).toList();
    } else if (_filtro == 'nao_respondidas') {
      filtradas = filtradas.where((p) => !p.temResposta).toList();
    }

    // Filtrar por busca
    if (_busca.isNotEmpty) {
      filtradas = filtradas
          .where(
            (p) =>
                p.questao.toLowerCase().contains(_busca.toLowerCase()) ||
                p.codigo.toLowerCase().contains(_busca.toLowerCase()),
          )
          .toList();
    }

    _todasPerguntas = filtradas;
    _currentIndex = 0;
  }

  int get totalPerguntas =>
      _secoes.fold(0, (sum, s) => sum + s.perguntas.length);

  int get perguntasRespondidas =>
      _secoes.fold(0, (sum, s) => sum + s.perguntasRespondidas);

  double get percentualConcluido =>
      totalPerguntas > 0 ? perguntasRespondidas / totalPerguntas : 0.0;

  PerguntaTriagem get _perguntaAtual => _todasPerguntas[_currentIndex];

  SecaoTriagem get _secaoAtual {
    return _secoes.firstWhere(
      (s) => s.perguntas.contains(_perguntaAtual),
      orElse: () => _secoes.first,
    );
  }

  void _proximaPergunta() {
    if (_currentIndex < _todasPerguntas.length - 1) {
      setState(() {
        _currentIndex++;
      });
    }
  }

  void _perguntaAnterior() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Respostas da Triagem',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: _buildFiltersAndSearch(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _todasPerguntas.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                // Indicador de progresso do slideshow
                Container(
                  margin: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pergunta ${_currentIndex + 1} de ${_todasPerguntas.length}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _perguntaAtual.temResposta
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _perguntaAtual.temResposta
                                  ? 'Respondida'
                                  : 'Não respondida',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _perguntaAtual.temResposta
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (_currentIndex + 1) / _todasPerguntas.length,
                        backgroundColor: Colors.grey[200],
                        color: const Color(0xFF5E54A4),
                        minHeight: 4,
                      ),
                    ],
                  ),
                ),
                // Card da pergunta atual
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: _buildPerguntaCard(_perguntaAtual, _secaoAtual),
                    ),
                  ),
                ),
                // Botões de navegação
                _buildNavigationButtons(),
              ],
            ),
    );
  }

  Widget _buildFiltersAndSearch() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Barra de busca
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _busca = value;
                  _atualizarListaPerguntas();
                });
              },
              decoration: InputDecoration(
                hintText: 'Buscar pergunta...',
                hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _busca.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          setState(() {
                            _busca = '';
                            _atualizarListaPerguntas();
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Filtros
          Row(
            children: [
              _buildFilterChip('Todas', 'todas'),
              const SizedBox(width: 8),
              _buildFilterChip('Respondidas', 'respondidas'),
              const SizedBox(width: 8),
              _buildFilterChip('Não Respondidas', 'nao_respondidas'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String valor) {
    final isSelected = _filtro == valor;
    return FilterChip(
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filtro = valor;
          _atualizarListaPerguntas();
        });
      },
      backgroundColor: Colors.white,
      selectedColor: const Color(0xFF5E54A4).withOpacity(0.2),
      checkmarkColor: const Color(0xFF5E54A4),
    );
  }

  Widget _buildPerguntaCard(PerguntaTriagem pergunta, SecaoTriagem secao) {
    final temResposta = pergunta.temResposta;
    final resposta = temResposta
        ? (pergunta.respostaSelecionada ?? pergunta.respostaAberta ?? '')
        : 'Não respondida';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho com cores
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: temResposta ? Colors.green : const Color(0xFF5E54A4),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        pergunta.codigo,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        secao.nome,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  pergunta.questao,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          // Corpo com resposta
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Resposta
                Text(
                  'RESPOSTA:',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[500],
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: temResposta
                        ? Colors.green.withOpacity(0.05)
                        : Colors.grey[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: temResposta
                          ? Colors.green.withOpacity(0.2)
                          : Colors.grey[200]!,
                    ),
                  ),
                  child: Text(
                    resposta,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: temResposta
                          ? const Color(0xFF1F294E)
                          : Colors.grey[500],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Estratégia Pedagógica
                if (pergunta.estrategiaPedagogica.isNotEmpty) ...[
                  const Divider(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.school, size: 20, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      Text(
                        'Estratégia Pedagógica',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pergunta.estrategiaPedagogica,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey[800],
                      height: 1.4,
                    ),
                  ),
                ],
                // Plano Familiar
                if (pergunta.planoFamiliar.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.family_restroom,
                        size: 20,
                        color: Colors.orange[700],
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Plano de Suporte Familiar',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.orange[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pergunta.planoFamiliar,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey[800],
                      height: 1.4,
                    ),
                  ),
                ],
                // Recomendação ao Especialista
                if (pergunta.recomendacaoEspecialista.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.medical_services,
                        size: 20,
                        color: Colors.purple[700],
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Recomendação ao Especialista',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.purple[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pergunta.recomendacaoEspecialista,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey[800],
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _currentIndex > 0 ? _perguntaAnterior : null,
              icon: const Icon(Icons.chevron_left),
              label: Text(
                'Anterior',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1F294E),
                side: const BorderSide(color: Color(0xFF1F294E)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _currentIndex < _todasPerguntas.length - 1
                  ? _proximaPergunta
                  : null,
              icon: const Icon(Icons.chevron_right),
              label: Text(
                'Próxima',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F294E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _filtro == 'respondidas' ? Icons.assignment_late : Icons.search_off,
            size: 64,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            _filtro == 'respondidas'
                ? 'Nenhuma pergunta respondida ainda'
                : _busca.isNotEmpty
                ? 'Nenhuma pergunta encontrada'
                : 'Nenhuma pergunta não respondida',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
          ),
          if (_busca.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  _busca = '';
                  _atualizarListaPerguntas();
                });
              },
              child: const Text('Limpar busca'),
            ),
        ],
      ),
    );
  }

  void _exportarRespostas() {
    // Exportar todas as respostas
    final texto = _triagemService.exportarRespostasParaTexto(
      widget.educandoNome,
    );

    // Mostrar diálogo com o texto ou salvar arquivo
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exportar Respostas'),
        content: const Text('Funcionalidade em desenvolvimento.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _compartilharRespostas() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Compartilhamento em desenvolvimento'),
        backgroundColor: Colors.orange,
      ),
    );
  }
}
