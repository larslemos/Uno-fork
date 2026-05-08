import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/messages/hat_messages_screen.dart';
import 'package:uno/services/chat_service.dart';
import 'package:uno/widgets/utilis/localfiles.dart';
import 'package:uno/core/api/api_service.dart';

class MensagensScreen extends StatefulWidget {
  const MensagensScreen({super.key});

  @override
  State<MensagensScreen> createState() => _MensagensScreenState();
}

class _MensagensScreenState extends State<MensagensScreen> {
  final ChatService _chatService = ChatService();
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = true;
  bool _chatInitialized = false;

  @override
  void initState() {
    super.initState();
    _inicializarChat();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _inicializarChat() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Buscar ID do usuário do seu backend
      final userData = await _apiService.getUserData();
      final backendUserId = userData?['user']?['id'];

      debugPrint('🔍 MensagensScreen: backendUserId = $backendUserId');

      if (backendUserId != null && backendUserId.isNotEmpty) {
        // Inicializar o chat com o ID do backend
        final initialized = await _chatService.init(backendUserId);

        if (initialized) {
          debugPrint('✅ ChatService inicializado com sucesso');
          setState(() {
            _chatInitialized = true;
            _isLoading = false;
          });
        } else {
          debugPrint('❌ Falha ao inicializar ChatService');
          setState(() {
            _chatInitialized = false;
            _isLoading = false;
          });
        }
      } else {
        debugPrint('⚠️ Usuário não autenticado no backend');
        setState(() {
          _chatInitialized = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Erro ao inicializar chat: $e');
      setState(() {
        _chatInitialized = false;
        _isLoading = false;
      });
    }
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
              const SizedBox(height: 10),
              Text(
                'Mensagens',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              _buildSearchBar(),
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

    if (!_chatInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Chat não disponível',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tente novamente mais tarde',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _inicializarChat,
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

    return StreamBuilder(
      stream: _chatService.getConversations(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'Erro: ${snapshot.error}',
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _inicializarChat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1F294E),
                  ),
                  child: Text(
                    'Tentar novamente',
                    style: GoogleFonts.poppins(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF1F294E)),
          );
        }

        final conversas = snapshot.data!.docs;

        if (conversas.isEmpty) {
          return _buildEmptyState();
        }

        // Filtrar conversas pela pesquisa
        List<QueryDocumentSnapshot> conversasFiltradas = conversas;
        if (_searchQuery.isNotEmpty) {
          conversasFiltradas = conversas.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final participantesNomes =
                data['participantes_nomes'] as Map<String, dynamic>;
            final currentBackendId = _chatService.getCurrentBackendUserId();

            String outroNome = '';
            for (var entry in participantesNomes.entries) {
              if (entry.key != currentBackendId) {
                outroNome = entry.value;
                break;
              }
            }
            return outroNome.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();
        }

        if (conversasFiltradas.isEmpty) {
          return Center(
            child: Text(
              'Nenhuma conversa encontrada',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
            ),
          );
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: conversasFiltradas.length,
          itemBuilder: (context, index) {
            return _buildConversaCard(conversasFiltradas[index]);
          },
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color.fromARGB(222, 182, 181, 181)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Pesquisar conversas...',
          hintStyle: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[400]),
          prefixIcon: Icon(Icons.search, color: Colors.grey[500], size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildConversaCard(QueryDocumentSnapshot conversaDoc) {
    final data = conversaDoc.data() as Map<String, dynamic>;
    final participantesNomes =
        data['participantes_nomes'] as Map<String, dynamic>;
    final currentBackendId = _chatService.getCurrentBackendUserId();

    // Encontrar o nome do outro participante
    String outroNome = 'Usuário';
    for (var entry in participantesNomes.entries) {
      if (entry.key != currentBackendId) {
        outroNome = entry.value;
        break;
      }
    }

    final ultimaMensagem = data['ultima_mensagem'] ?? 'Nenhuma mensagem';
    final ultimaAtualizacao = data['ultima_atualizacao'] as Timestamp?;

    // Formatar horário
    String horario = _chatService.formatTimestamp(ultimaAtualizacao);

    return FutureBuilder<int>(
      future: _chatService.getUnreadCount(conversaDoc.id),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return InkWell(
          onTap: () async {
            await _chatService.markMessagesAsRead(conversaDoc.id);
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatMessagesScreen(
                    conversaId: conversaDoc.id,
                    nomeContato: outroNome,
                  ),
                ),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Image.asset(
                    Localfiles.perfil,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.grey[300],
                      child: Text(
                        outroNome.isNotEmpty ? outroNome[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            outroNome,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1F294E),
                            ),
                          ),
                          Text(
                            horario,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ultimaMensagem,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: unreadCount > 0
                                    ? Colors.black
                                    : Colors.grey[600],
                                fontWeight: unreadCount > 0
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (unreadCount > 0)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Color(0xFF1F294E),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$unreadCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Nenhuma conversa',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Suas conversas aparecerão aqui',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              // TODO: Implementar criar nova conversa
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Em breve: iniciar nova conversa'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(Icons.add, color: Colors.white),
            label: Text(
              'Nova conversa',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F294E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
