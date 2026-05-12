// lib/screens/triagem/triagem_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/models/triagem_respostas.dart';
import 'dart:math' as math;
import 'package:uno/widgets/utilis/localfiles.dart';
import 'package:uno/services/triagem_service.dart';
import 'secao_perguntas_screen.dart';

class TriagemScreen extends StatefulWidget {
  final String educandoNome;
  final String educandoId;

  const TriagemScreen({
    super.key,
    required this.educandoNome,
    required this.educandoId,
  });

  @override
  State<TriagemScreen> createState() => _TriagemScreenState();
}

class _TriagemScreenState extends State<TriagemScreen> {
  final TriagemService _triagemService = TriagemService();

  late List<TriagemCategoria> _categorias;
  bool _isLoading = true;
  bool _isSyncing = false;

  final Map<String, String> _categoriaToSecaoCodigo = {
    'Histórico Escolar': 'I',
    'Visão': 'II',
    'Audição': 'III',
    'Mobilidade e Motricidade': 'IV',
    'Avaliação Cognitiva e Funcional': 'V',
    'Comunicação e Linguagem': 'VI',
    'Autonomia Funcional': 'VII',
    'Saúde Mental': 'VIII',
  };

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _triagemService.carregarPerguntas();
      await _triagemService.carregarRespostasSalvas(widget.educandoId);
      await _triagemService.sincronizarBackend();

      final historicoStats = _getSecaoStats('I', fallbackTotal: 5);
      final visaoStats = _getSecaoStats('II', fallbackTotal: 5);
      final audicaoStats = _getSecaoStats('III', fallbackTotal: 4);
      final mobilidadeStats = _getSecaoStats('IV', fallbackTotal: 5);
      final cognitivaStats = _getSecaoStats('V', fallbackTotal: 6);
      final comunicacaoStats = _getSecaoStats('VI', fallbackTotal: 7);
      final autonomiaStats = _getSecaoStats('VII', fallbackTotal: 6);
      final saudeMentalStats = _getSecaoStats('VIII', fallbackTotal: 10);

      _categorias = [
        TriagemCategoria(
          nome: 'Histórico Escolar',
          icone: Localfiles.his,
          status: _getStatusFromSecao(historicoStats['status']),
          questoesRespondidas: historicoStats['respondidas'],
          totalQuestoes: historicoStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao('Histórico Escolar'),
        ),
        TriagemCategoria(
          nome: 'Visão',
          icone: Localfiles.eye2,
          status: _getStatusFromSecao(visaoStats['status']),
          questoesRespondidas: visaoStats['respondidas'],
          totalQuestoes: visaoStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao('Visão'),
        ),
        TriagemCategoria(
          nome: 'Audição',
          icone: Localfiles.ear,
          status: _getStatusFromSecao(audicaoStats['status']),
          questoesRespondidas: audicaoStats['respondidas'],
          totalQuestoes: audicaoStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao('Audição'),
        ),
        TriagemCategoria(
          nome: 'Comunicação e Linguagem',
          icone: Localfiles.com,
          status: _getStatusFromSecao(comunicacaoStats['status']),
          questoesRespondidas: comunicacaoStats['respondidas'],
          totalQuestoes: comunicacaoStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao('Comunicação e Linguagem'),
        ),
        TriagemCategoria(
          nome: 'Avaliação Cognitiva e Funcional',
          icone: Localfiles.av,
          status: _getStatusFromSecao(cognitivaStats['status']),
          questoesRespondidas: cognitivaStats['respondidas'],
          totalQuestoes: cognitivaStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao(
            'Avaliação Cognitiva e Funcional',
          ),
        ),
        TriagemCategoria(
          nome: 'Mobilidade e Motricidade',
          icone: Localfiles.mob,
          status: _getStatusFromSecao(mobilidadeStats['status']),
          questoesRespondidas: mobilidadeStats['respondidas'],
          totalQuestoes: mobilidadeStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao('Mobilidade e Motricidade'),
        ),
        TriagemCategoria(
          nome: 'Autonomia Funcional',
          icone: Localfiles.auto,
          status: _getStatusFromSecao(autonomiaStats['status']),
          questoesRespondidas: autonomiaStats['respondidas'],
          totalQuestoes: autonomiaStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao('Autonomia Funcional'),
        ),
        TriagemCategoria(
          nome: 'Saúde Mental',
          icone: Localfiles.sm,
          status: _getStatusFromSecao(saudeMentalStats['status']),
          questoesRespondidas: saudeMentalStats['respondidas'],
          totalQuestoes: saudeMentalStats['total'],
          ultimaAtualizacao: _getUltimaAtualizacao(
            'Saúde Mental e Bem-Estar Emocional',
          ),
        ),
      ];
    } catch (e) {
      debugPrint('Erro ao carregar dados: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao carregar triagem: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  CategoriaStatus _getStatusFromSecao(String status) {
    switch (status) {
      case 'completa':
        return CategoriaStatus.completa;
      case 'emProgresso':
        return CategoriaStatus.emProgresso;
      default:
        return CategoriaStatus.naoIniciado;
    }
  }

  Map<String, dynamic> _getSecaoStats(
    String secaoCodigo, {
    required int fallbackTotal,
  }) {
    final secao = _triagemService.buscarSecaoPorCodigo(
      widget.educandoId,
      secaoCodigo,
    );

    if (secao == null) {
      return {
        'status': 'naoIniciado',
        'respondidas': 0,
        'total': fallbackTotal,
      };
    }

    final isConcluida = _triagemService.isSecaoConcluida(
      widget.educandoId,
      secaoCodigo,
    );

    return {
      'status': isConcluida ? 'completa' : secao.status.name,
      'respondidas': isConcluida
          ? secao.totalPerguntas
          : secao.perguntasRespondidas,
      'total': secao.totalPerguntas,
    };
  }

  String _getUltimaAtualizacao(String secaoNome) {
    final ultimaData = _triagemService.getUltimaAtualizacaoSecao(
      widget.educandoId,
      secaoNome,
    );

    if (ultimaData == null) return 'nunca';

    final now = DateTime.now();
    final difference = now.difference(ultimaData);

    if (difference.inDays > 0) {
      return 'há ${difference.inDays} dia(s)';
    } else if (difference.inHours > 0) {
      return 'há ${difference.inHours} hora(s)';
    } else if (difference.inMinutes > 0) {
      return 'há ${difference.inMinutes} minuto(s)';
    } else {
      return 'agora mesmo';
    }
  }

  Future<void> _sincronizarManual() async {
    setState(() {
      _isSyncing = true;
    });

    try {
      await _triagemService.sincronizarBackend();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Dados sincronizados com sucesso!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        await _carregarDados();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Erro ao sincronizar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
        });
      }
    }
  }

  void _visualizarRespostas() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VisualizarRespostasScreen(
          educandoNome: widget.educandoNome,
          educandoId: widget.educandoId,
        ),
      ),
    ).then((_) => _carregarDados());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F0E8),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Triagem do ${widget.educandoNome}',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.visibility_outlined,
              color: Color(0xFF1F294E),
            ),
            onPressed: _visualizarRespostas,
            tooltip: 'Ver respostas',
          ),
          IconButton(
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF1F294E),
                      ),
                    ),
                  )
                : const Icon(Icons.sync, color: Color(0xFF1F294E)),
            onPressed: _isSyncing ? null : _sincronizarManual,
            tooltip: 'Sincronizar',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _carregarDados,
              color: const Color(0xFF1F294E),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Triagem do ${widget.educandoNome}',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1F294E),
                              ),
                            ),
                          ),
                          _buildAddButton(),
                        ],
                      ),
                      const SizedBox(height: 24),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _categorias.length,
                        itemBuilder: (context, index) =>
                            _buildCategoriaCard(_categorias[index]),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _novaTriagem,
      child: Container(
        width: 45,
        height: 45,
        decoration: const BoxDecoration(
          color: Color(0xFF1F294E),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCategoriaCard(TriagemCategoria categoria) {
    return GestureDetector(
      onTap: () => _navegarParaSecao(categoria.nome),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF9F0),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  categoria.icone,
                  width: 30,
                  height: 30,
                  errorBuilder: (c, e, s) =>
                      const Icon(Icons.folder_open, color: Color(0xFF1F294E)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    categoria.nome,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1F294E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildWavyProgressBar(categoria),
            const SizedBox(height: 12),
            _buildFooter(categoria),
          ],
        ),
      ),
    );
  }

  Widget _buildWavyProgressBar(TriagemCategoria categoria) {
    double progress = categoria.totalQuestoes > 0
        ? categoria.questoesRespondidas / categoria.totalQuestoes
        : 0;
    int flexProgress = (progress * 100).toInt();
    int flexRemaining = 100 - flexProgress;

    return Column(
      children: [
        SizedBox(
          height: 20,
          child: Row(
            children: [
              if (flexProgress > 0)
                Expanded(
                  flex: flexProgress,
                  child: CustomPaint(
                    painter: SquigglePainter(
                      color: _getProgressColor(categoria.status),
                      isWavy: categoria.status == CategoriaStatus.emProgresso,
                    ),
                  ),
                ),
              if (flexProgress > 0 && flexRemaining > 0)
                const SizedBox(width: 10),
              if (flexRemaining > 0)
                Expanded(
                  flex: flexRemaining,
                  child: Center(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2D9F3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${categoria.questoesRespondidas}/${categoria.totalQuestoes} questões respondidas',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(TriagemCategoria categoria) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 4,
              backgroundColor: _getProgressColor(categoria.status),
            ),
            const SizedBox(width: 6),
            Text(
              _getStatusText(categoria.status),
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ],
        ),
        Text(
          'última atualização: ${categoria.ultimaAtualizacao}',
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Color _getProgressColor(CategoriaStatus status) {
    switch (status) {
      case CategoriaStatus.completa:
        return Colors.green;
      case CategoriaStatus.emProgresso:
        return const Color(0xFF5E54A4);
      case CategoriaStatus.naoIniciado:
        return const Color(0xFF9B8AAA);
    }
  }

  String _getStatusText(CategoriaStatus status) {
    switch (status) {
      case CategoriaStatus.completa:
        return 'Completo';
      case CategoriaStatus.emProgresso:
        return 'Em progresso';
      case CategoriaStatus.naoIniciado:
        return 'Não iniciado';
    }
  }

  void _navegarParaSecao(String categoriaNome) {
    final secaoCodigo = _categoriaToSecaoCodigo[categoriaNome];
    if (secaoCodigo != null) {
      // CORREÇÃO: Passar o educandoId para buscar a seção correta
      final secao = _triagemService.buscarSecaoPorCodigo(
        widget.educandoId,
        secaoCodigo,
      );
      if (secao != null) {
        final imagemSecao = _getImagemSecao(categoriaNome);
        final isLastSecao = categoriaNome == 'Saúde Mental';

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SecaoPerguntasScreen(
              educandoId: widget.educandoId,
              educandoNome: widget.educandoNome,
              secao: secao,
              onProgressAtualizado: () => _carregarDados(),
              imagemSecao: imagemSecao,
              isLastSecao: isLastSecao,
            ),
          ),
        ).then((_) => _carregarDados());
      }
    }
  }

  String _getImagemSecao(String categoriaNome) {
    switch (categoriaNome) {
      case 'Histórico Escolar':
        return Localfiles.his;
      case 'Visão':
        return Localfiles.eye2;
      case 'Audição':
        return Localfiles.ear;
      case 'Comunicação e Linguagem':
        return Localfiles.com;
      case 'Avaliação Cognitiva e Funcional':
        return Localfiles.av;
      case 'Mobilidade e Motricidade':
        return Localfiles.mob;
      case 'Autonomia Funcional':
        return Localfiles.auto;
      case 'Saúde Mental':
        return Localfiles.sm;
      default:
        return '';
    }
  }

  void _novaTriagem() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Nova Triagem',
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Tem certeza que deseja iniciar uma nova triagem? A nova ficha será criada no backend.',
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Cancelar', style: GoogleFonts.poppins()),
          ),
          TextButton(
            onPressed: () async {
              await _triagemService.resetarRespostasEducando(widget.educandoId);
              await _carregarDados();
              if (!mounted || !dialogContext.mounted) return;

              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Nova triagem criada no backend!'),
                ),
              );
            },
            child: Text(
              'Reiniciar',
              style: GoogleFonts.poppins(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class SquigglePainter extends CustomPainter {
  final Color color;
  final bool isWavy;

  SquigglePainter({required this.color, required this.isWavy});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height / 2);

    if (isWavy) {
      const double waveWidth = 25.0;
      const double amplitude = 4.0;

      for (double x = 0; x <= size.width; x += 1) {
        double y =
            (size.height / 2) + math.sin(x / waveWidth * math.pi) * amplitude;
        path.lineTo(x, y);
      }
    } else {
      path.lineTo(size.width, size.height / 2);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SquigglePainter oldDelegate) => false;
}

enum CategoriaStatus { completa, emProgresso, naoIniciado }

class TriagemCategoria {
  final String nome, icone, ultimaAtualizacao;
  final CategoriaStatus status;
  final int questoesRespondidas, totalQuestoes;

  TriagemCategoria({
    required this.nome,
    required this.icone,
    required this.status,
    required this.questoesRespondidas,
    required this.totalQuestoes,
    required this.ultimaAtualizacao,
  });
}
