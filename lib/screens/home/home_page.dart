import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/models/educando_data.dart';
import 'package:uno/screens/home/mensagens_screen.dart';
import 'package:uno/screens/home/register.dart';
import 'package:uno/screens/triagem/triagem_screen.dart';
import 'package:uno/services/chat_service.dart';
import 'package:uno/services/message_notification_service.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ChatService _chatService = ChatService();
  List<EducandoData> _educandos = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _carregarEducandos();
    _prepararMensagens();
  }

  Future<void> _prepararMensagens() async {
    final ready =
        _chatService.isInitialized || await _chatService.initFromStoredUser();
    if (ready) {
      await MessageNotificationService().startListening();
      if (mounted) setState(() {});
    }
  }

  Future<void> _carregarEducandos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiService = ApiService();
      final response = await apiService.getMyChildren();

      if (response.containsKey('data')) {
        final List<dynamic> childrenData = response['data'];
        final List<EducandoData> educandos = [];

        for (var child in childrenData) {
          final person = child['person'] ?? {};
          final triages = child['triages'] ?? [];

          // Determinar status baseado nas triagens
          String status;
          Color statusColor;

          // Verificar se existe alguma triagem completa
          final hasCompleteTriage = triages.any(
            (t) => t['is_complete'] == true,
          );

          if (hasCompleteTriage) {
            status = 'Completo';
            statusColor = Colors.blue;
          } else {
            status = 'Em Progresso';
            statusColor = const Color(0xFF9C27B0); // Roxo
          }

          educandos.add(
            EducandoData(
              id: child['id'] ?? '',
              nome: person['full_name'] ?? 'Sem nome',
              status: status,
              statusColor: statusColor,
              ultimaAtualizacao: _formatarDataAtualizacao(child['updated_at']),
              dataNascimento: person['date_of_birth'],
              genero: person['gender'],
              escola: child['entity']?['name'],
              classe: child['grade']?['name'],
            ),
          );
        }

        setState(() {
          _educandos = educandos;
          _isLoading = false;
        });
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

  Future<void> _refreshEducandos() async {
    setState(() {
      _isRefreshing = true;
    });

    try {
      final apiService = ApiService();
      final response = await apiService.getMyChildren();

      if (response.containsKey('data')) {
        final List<dynamic> childrenData = response['data'];
        final List<EducandoData> educandos = [];

        for (var child in childrenData) {
          final person = child['person'] ?? {};
          final triages = child['triages'] ?? [];

          String status;
          Color statusColor;

          final hasCompleteTriage = triages.any(
            (t) => t['is_complete'] == true,
          );

          if (hasCompleteTriage) {
            status = 'Completo';
            statusColor = Colors.blue;
          } else {
            status = 'Em Progresso';
            statusColor = const Color(0xFF9C27B0); // Roxo
          }

          educandos.add(
            EducandoData(
              id: child['id'] ?? '',
              nome: person['full_name'] ?? 'Sem nome',
              status: status,
              statusColor: statusColor,
              ultimaAtualizacao: _formatarDataAtualizacao(child['updated_at']),
              dataNascimento: person['date_of_birth'],
              genero: person['gender'],
              escola: child['entity']?['name'],
              classe: child['grade']?['name'],
            ),
          );
        }

        setState(() {
          _educandos = educandos;
          _isRefreshing = false;
        });
      }
    } catch (e) {
      setState(() {
        _isRefreshing = false;
        _errorMessage = _getErrorMessage(e);
      });
    }
  }

  String _formatarDataAtualizacao(String? dateTimeString) {
    if (dateTimeString == null) return 'agora mesmo';

    try {
      final dateTime = DateTime.parse(dateTimeString);
      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inDays > 0) {
        return '${difference.inDays} dia(s) atrás';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hora(s) atrás';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minuto(s) atrás';
      } else {
        return 'agora mesmo';
      }
    } catch (e) {
      return 'agora mesmo';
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

  void _adicionarEducando(EducandoData novoEducando) {
    setState(() {
      _educandos.insert(0, novoEducando);
    });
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset(
                    Localfiles.logo2,
                    width: 140,
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.school,
                      size: 40,
                      color: Color(0xFF1F294E),
                    ),
                  ),
                  _buildNotificationBell(),
                ],
              ),
              const SizedBox(height: 10),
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
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationBell() {
    if (!_chatService.isInitialized) {
      return IconButton(
        icon: const Icon(
          Icons.notifications_none_outlined,
          color: Colors.grey,
          size: 28,
        ),
        onPressed: _openMessages,
      );
    }

    return StreamBuilder<int>(
      stream: _chatService.getTotalUnreadCount(),
      builder: (context, snapshot) {
        final unread = snapshot.data ?? 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: Icon(
                unread > 0
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined,
                color: unread > 0 ? const Color(0xFF1F294E) : Colors.grey,
                size: 28,
              ),
              onPressed: _openMessages,
            ),
            if (unread > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    unread > 99 ? '99+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _openMessages() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MensagensScreen()),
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
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _refreshEducandos,
      color: const Color(0xFF1F294E),
      child: ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          ..._educandos
              .map((educando) => _buildEducandoCard(educando))
              .toList(),
          const SizedBox(height: 8),
          _buildAddButton(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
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
            'Clique no botão abaixo para adicionar',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 32),
          _buildAddButton(),
        ],
      ),
    );
  }

  Widget _buildEducandoCard(EducandoData educando) {
    return GestureDetector(
      onTap: () {
        _navegarParaDetalhes(educando);
      },
      child: Container(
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
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          educando.nome,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F294E),
                          ),
                        ),
                        if (educando.escola != null)
                          Text(
                            educando.escola!,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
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
                      fontSize: 8,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navegarParaDetalhes(EducandoData educando) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TriagemScreen(educandoNome: educando.nome, educandoId: educando.id),
      ),
    ).then((_) {
      // Quando voltar da tela de triagem, recarregar os dados para atualizar o status
      _carregarEducandos();
    });
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () async {
        final novoEducando = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const RegisterEducandoScreen(),
          ),
        );

        if (novoEducando != null && novoEducando is EducandoData) {
          _adicionarEducando(novoEducando);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${novoEducando.nome} foi adicionado com sucesso!',
                ),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      },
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
              mainAxisAlignment: MainAxisAlignment.center,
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

// Modelo de Dados
