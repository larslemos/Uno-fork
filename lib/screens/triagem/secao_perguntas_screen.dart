// lib/screens/triagem/secao_perguntas_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import '../../models/triagem_models.dart';
import '../../services/triagem_service.dart';
import 'parabens_screen.dart';

class SecaoPerguntasScreen extends StatefulWidget {
  final String educandoId;
  final String educandoNome;
  final SecaoTriagem secao;
  final VoidCallback onProgressAtualizado;
  final String imagemSecao;
  final bool isLastSecao;

  const SecaoPerguntasScreen({
    super.key,
    required this.educandoId,
    required this.educandoNome,
    required this.secao,
    required this.onProgressAtualizado,
    required this.imagemSecao,
    this.isLastSecao = false,
  });

  @override
  State<SecaoPerguntasScreen> createState() => _SecaoPerguntasScreenState();
}

class _SecaoPerguntasScreenState extends State<SecaoPerguntasScreen> {
  final TriagemService _triagemService = TriagemService();
  late List<PerguntaTriagem> _perguntasVisiveis;
  Map<String, String?> _respostas = {};
  final Map<String, TextEditingController> _textControllers = {};
  int _currentIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _carregarRespostas();
  }

  @override
  void dispose() {
    // Liberar os controladores ao sair da tela
    for (var controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _carregarRespostas() {
    for (var pergunta in widget.secao.perguntas) {
      if (pergunta.temResposta) {
        _respostas[pergunta.codigo] =
            pergunta.respostaSelecionada ?? pergunta.respostaAberta;
      }

      // Criar controlador para cada pergunta que pode ter campo aberto
      if (pergunta.tipo == TipoPergunta.register) {
        _textControllers[pergunta.codigo] = TextEditingController(
          text: pergunta.respostaAberta ?? '',
        );
      }
    }

    _atualizarPerguntasVisiveis();
  }

  void _atualizarPerguntasVisiveis() {
    _perguntasVisiveis = widget.secao.perguntas
        .where((p) => _triagemService.isPerguntaVisivel(p, _respostas))
        .toList();
  }

  void _atualizarResposta(
    PerguntaTriagem pergunta,
    String valor, {
    String? respostaAberta,
  }) async {
    setState(() {
      pergunta.setResposta(valor, respostaAbertaValor: respostaAberta);
      _respostas[pergunta.codigo] = valor;
      _atualizarPerguntasVisiveis();
    });

    // Salvar localmente e enviar para backend
    await _triagemService.salvarResposta(
      widget.educandoId,
      pergunta.codigo,
      valor,
      respostaAberta: respostaAberta,
    );
  }

  void _proximaPergunta() {
    final perguntaAtual = _perguntasVisiveis[_currentIndex];

    if (!perguntaAtual.temResposta) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecione uma resposta antes de continuar'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_currentIndex < _perguntasVisiveis.length - 1) {
      setState(() {
        _currentIndex++;
      });
    } else {
      _finalizarSecao();
    }
  }

  Future<void> _finalizarSecao() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Enviar todas as respostas da secção para o backend
      await _enviarSecaoParaBackend();

      // Atualizar progresso na tela anterior
      widget.onProgressAtualizado();

      if (!mounted) return;

      if (widget.isLastSecao) {
        // Finalizar triagem completa no backend
        await _finalizarTriagemCompleta();

        if (!mounted) return;

        // Navegar para a tela de parabéns
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ParabensScreen(
              educandoNome: widget.educandoNome,
              educandoId: widget.educandoId,
              onVoltar: () {
                Navigator.popUntil(context, (route) => route.isFirst);
              },
            ),
          ),
        );
      } else {
        // Mostrar snackbar e voltar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🎉 Secção "${widget.secao.nome}" concluída!',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );

        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao salvar: ${e.toString()}',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _enviarSecaoParaBackend() async {
    // Coletar todas as respostas da secção atual
    final payload = <String, dynamic>{};

    for (var pergunta in widget.secao.perguntas) {
      if (pergunta.temResposta) {
        final valor = pergunta.respostaAberta ?? pergunta.respostaSelecionada;
        if (valor != null && valor.isNotEmpty) {
          payload[pergunta.codigo] = valor;
        }
      }
    }

    if (payload.isEmpty) return;

    // Enviar conforme o tipo de secção
    switch (widget.secao.codigo) {
      case 'I': // Histórico Escolar
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'II': // Visão
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'III': // Audição
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'IV': // Mobilidade
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'V': // Cognição
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'VI': // Comunicação
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'VII': // Autonomia
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
      case 'VIII': // Saúde Mental
        await _triagemService.enviarSecaoCompleta(
          widget.educandoId,
          widget.secao.codigo,
        );
        break;
    }
  }

  Future<void> _finalizarTriagemCompleta() async {
    await _triagemService.finalizarTriagem(
      widget.educandoId,
      observations: 'Triagem concluída via app Guardian',
    );
  }

  void _perguntaAnterior() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
    }
  }

  PerguntaTriagem get _perguntaAtual => _perguntasVisiveis[_currentIndex];

  double get _progressoGeral {
    return _perguntasVisiveis.isEmpty
        ? 0
        : (_currentIndex + 1) / _perguntasVisiveis.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F0E8),
        elevation: 0,
        leadingWidth: 40,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => _showExitDialog(),
        ),
        title: _buildAppBarProgress(),
        centerTitle: false,
      ),
      body: _isLoading
          ? _buildLoadingState()
          : _perguntasVisiveis.isEmpty
          ? _buildEmptyState()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSecaoHeader(),
                  const SizedBox(height: 24),
                  _buildPerguntaText(),
                  const SizedBox(height: 24),
                  ..._buildOpcoesResposta(),
                  if (_perguntaAtual.tipo == TipoPergunta.register &&
                      _perguntaAtual.respostaSelecionada == 'resposta_aberta')
                    _buildCampoAberto(),
                  const SizedBox(height: 30),
                  _buildNavigationButtons(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1F294E)),
          ),
          SizedBox(height: 16),
          Text('Salvando respostas...'),
        ],
      ),
    );
  }

  Widget _buildSecaoHeader() {
    return Row(
      children: [
        if (widget.imagemSecao.isNotEmpty)
          Image.asset(
            widget.imagemSecao,
            width: 28,
            height: 28,
            errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.folder_outlined, size: 28),
          )
        else
          const Icon(Icons.folder_outlined, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            widget.secao.nome,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F294E),
            ),
          ),
        ),
        if (_errorMessage != null)
          Icon(Icons.error_outline, color: Colors.red[400], size: 20),
      ],
    );
  }

  Widget _buildPerguntaText() {
    return Text(
      _perguntaAtual.questao,
      style: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF1F294E),
        height: 1.3,
      ),
    );
  }

  List<Widget> _buildOpcoesResposta() {
    return _perguntaAtual.opcoes
        .map((opcao) => _buildOpcaoRespostaCard(opcao))
        .toList();
  }

  Widget _buildOpcaoRespostaCard(OpcaoResposta opcao) {
    final isSelected = _perguntaAtual.respostaSelecionada == opcao.valor;

    return GestureDetector(
      onTap: () => _atualizarResposta(_perguntaAtual, opcao.valor),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE8F0FE) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF2196F3) : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isSelected ? const Color(0xFF2196F3) : Colors.grey[400],
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                opcao.valor,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? const Color(0xFF1F294E)
                      : Colors.grey[700],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampoAberto() {
    // Reutilizar o controlador existente ou criar um novo
    final controller = _textControllers.putIfAbsent(
      _perguntaAtual.codigo,
      () => TextEditingController(text: _perguntaAtual.respostaAberta ?? ''),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TextField(
        maxLines: 3,
        controller: controller,
        onChanged: (value) {
          // Garantir que o cursor fique no final do texto
          if (controller.selection !=
              TextSelection.fromPosition(
                TextPosition(offset: controller.text.length),
              )) {
            controller.selection = TextSelection.fromPosition(
              TextPosition(offset: controller.text.length),
            );
          }

          _atualizarResposta(
            _perguntaAtual,
            'resposta_aberta',
            respostaAberta: value,
          );
        },
        decoration: InputDecoration(
          hintText: 'Escreva aqui...',
          fillColor: Colors.white,
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF2196F3), width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    final isLast = _currentIndex == _perguntasVisiveis.length - 1;
    final canNext = _perguntaAtual.temResposta;

    return Row(
      children: [
        if (_currentIndex > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: _perguntaAnterior,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1F294E),
                side: const BorderSide(color: Color(0xFF1F294E)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Anterior',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        if (_currentIndex > 0) const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: canNext && !_isLoading ? _proximaPergunta : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F294E),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[400],
              disabledForegroundColor: Colors.white.withOpacity(0.8),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    isLast ? 'FINALIZAR' : 'PRÓXIMA',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBarProgress() {
    double progress = _progressoGeral;
    int flexProgress = (progress * 100).toInt();
    int flexRemaining = 100 - flexProgress;

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 14,
            child: Row(
              children: [
                if (flexProgress > 0)
                  Expanded(
                    flex: flexProgress,
                    child: CustomPaint(
                      painter: AppBarSquigglePainter(
                        color: const Color(0xFF5E54A4),
                      ),
                    ),
                  ),
                if (flexProgress > 0 && flexRemaining > 0)
                  const SizedBox(width: 8),
                if (flexRemaining > 0)
                  Expanded(
                    flex: flexRemaining,
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2D9F3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${_currentIndex + 1}/${_perguntasVisiveis.length}',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF5E54A4),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Nenhuma pergunta disponível',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showExitDialog() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Sair da Triagem?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Seu progresso foi salvo. Você pode continuar depois.',
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Continuar',
              style: GoogleFonts.poppins(color: const Color(0xFF1F294E)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sair', style: GoogleFonts.poppins(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      Navigator.pop(context);
    }
  }
}

class AppBarSquigglePainter extends CustomPainter {
  final Color color;

  const AppBarSquigglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height / 2);

    const double waveWidth = 15.0;
    const double amplitude = 3.0;

    for (double x = 0; x <= size.width; x += 1) {
      double y =
          (size.height / 2) + math.sin(x / waveWidth * math.pi) * amplitude;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant AppBarSquigglePainter oldDelegate) => false;
}
