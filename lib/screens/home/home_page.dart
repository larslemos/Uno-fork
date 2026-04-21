import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<EducandoData> _educandos = [
    EducandoData(
      nome: 'Vlad Nguila',
      status: 'Completo',
      statusColor: Colors.green,
      ultimaAtualizacao: 'há 2 dias',
    ),
    EducandoData(
      nome: 'Denilson Tech',
      status: 'Em progresso',
      statusColor: const Color(0xFF9C27B0),
      ultimaAtualizacao: 'há 2 dias',
    ),
  ];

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
              // 1. CABEÇALHO (Logo e Notificações)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset(
                    Localfiles.logo2,
                    width: 140, // Tamanho ajustado para não dominar a tela
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.school,
                      size: 40,
                      color: Color(0xFF1F294E),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.notifications_none_outlined,
                      color: Colors.grey,
                      size: 28,
                    ),
                    onPressed: () {},
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 2. TÍTULOS
              Text(
                'Seus educandos',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Selecione o educando para continuar',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),

              const SizedBox(height: 24),

              // 3. ÁREA DE CONTEÚDO (Lista + Botão Adicionar)
              // O Expanded faz com que esta área use todo o espaço até a BottomBar
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // Cards dos Educandos
                    ..._educandos
                        .map((educando) => _buildEducandoCard(educando))
                        .toList(),

                    const SizedBox(height: 8),

                    // Widget Adicionar Educando
                    _buildAddButton(),

                    // Espaço extra no final para não "colar" na barra de navegação
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget para construir o Card do Educando
  Widget _buildEducandoCard(EducandoData educando) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color.fromARGB(100, 255, 244, 220),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color.fromARGB(222, 182, 181, 181),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Image.asset(
                    Localfiles.perfil,
                    width: 30,
                    height: 30,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 30,
                      height: 30,
                      color: Colors.grey[300],
                      child: const Icon(Icons.person, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    educando.nome,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F294E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: educando.statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  educando.status,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[700],
                  ),
                ),
                const Spacer(),
                Text(
                  'Última atualização: ${educando.ultimaAtualizacao}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Widget para construir o botão de adicionar com borda tracejada
  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () {},
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 240, 240, 238),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Image.asset(
                  Localfiles.add,
                  width: 24,
                  height: 24,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.add_circle_outline, size: 24),
                ),
                const SizedBox(width: 12),
                Text(
                  'Adicionar educando',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
          // A borda tracejada por cima do container
          Positioned.fill(
            child: CustomPaint(
              painter: DashedBorderPainter(
                color: Colors.black.withOpacity(0.3),
                strokeWidth: 1.5,
                dashPattern: const [8, 4],
                borderRadius: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Modelo de Dados
class EducandoData {
  final String nome;
  final String status;
  final Color statusColor;
  final String ultimaAtualizacao;

  EducandoData({
    required this.nome,
    required this.status,
    required this.statusColor,
    required this.ultimaAtualizacao,
  });
}

// Painter para a borda tracejada (mantido conforme seu original)
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;
  final double borderRadius;

  DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashPattern,
    this.borderRadius = 16,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    final path = Path()..addRRect(rrect);

    final metrics = path.computeMetrics().toList();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final startDistance = distance;
        final endDistance = (distance + dashPattern[0]) > metric.length
            ? metric.length
            : distance + dashPattern[0];

        final extractPath = metric.extractPath(startDistance, endDistance);
        canvas.drawPath(extractPath, paint);

        distance += dashPattern[0] + dashPattern[1];
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
