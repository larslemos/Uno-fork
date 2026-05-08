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

  List<PerguntaTriagem> _perguntasRespondidas = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    try {
      await _triagemService.carregarPerguntas();
      await _triagemService.carregarRespostasSalvas(widget.educandoId);

      final secoes = _triagemService.getSecoesPorEducando(widget.educandoId);

      // Filtrar APENAS perguntas que têm resposta
      final todasPerguntas = <PerguntaTriagem>[];
      for (var secao in secoes) {
        for (var pergunta in secao.perguntas) {
          if (pergunta.temResposta) {
            todasPerguntas.add(pergunta);
          }
        }
      }

      setState(() {
        _perguntasRespondidas = todasPerguntas;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Erro ao carregar: $e');
    }
  }

  void _atualizarListaPerguntas() {
    if (_busca.isEmpty) return;

    final filtradas = _perguntasRespondidas.where((p) {
      return p.questao.toLowerCase().contains(_busca.toLowerCase()) ||
          p.codigo.toLowerCase().contains(_busca.toLowerCase());
    }).toList();

    setState(() {
      _perguntasRespondidas = filtradas;
      _currentIndex = 0;
    });
  }

  void _resetarFiltro() {
    setState(() {
      _busca = '';
    });
    _carregarDados(); // Recarregar todas as respondidas
  }

  PerguntaTriagem get _perguntaAtual => _perguntasRespondidas[_currentIndex];

  void _proximaPergunta() {
    if (_currentIndex < _perguntasRespondidas.length - 1) {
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
          'Minhas Respostas',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: _buildSearchBar(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _perguntasRespondidas.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                // Indicador de progresso
                Container(
                  margin: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pergunta ${_currentIndex + 1} de ${_perguntasRespondidas.length}',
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
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Respondida',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.green,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value:
                            (_currentIndex + 1) / _perguntasRespondidas.length,
                        backgroundColor: Colors.grey[200],
                        color: Colors.green,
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
                      child: _buildRespostaCard(_perguntaAtual),
                    ),
                  ),
                ),
                // Botões de navegação
                _buildNavigationButtons(),
              ],
            ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          onChanged: (value) {
            setState(() {
              _busca = value;
            });
            if (value.isEmpty) {
              _carregarDados();
            } else {
              _atualizarListaPerguntas();
            }
          },
          decoration: InputDecoration(
            hintText: 'Buscar nas respostas...',
            hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _busca.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: _resetarFiltro,
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildRespostaCard(PerguntaTriagem pergunta) {
    final resposta =
        pergunta.respostaSelecionada ?? pergunta.respostaAberta ?? '';

    // Encontrar a secão da pergunta
    final secoes = _triagemService.getSecoesPorEducando(widget.educandoId);
    String secaoNome = '';
    for (var secao in secoes) {
      if (secao.perguntas.contains(pergunta)) {
        secaoNome = secao.nome;
        break;
      }
    }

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
          // Cabeçalho
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                        secaoNome,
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
                Text(
                  'SUA RESPOSTA:',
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
                    color: Colors.green.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.withOpacity(0.2)),
                  ),
                  child: Text(
                    resposta,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF1F294E),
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
              onPressed: _currentIndex < _perguntasRespondidas.length - 1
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
          Icon(Icons.assignment_late, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Nenhuma resposta registrada ainda',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Responda às perguntas da triagem para vê-las aqui',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
