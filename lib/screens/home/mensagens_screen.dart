import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/mensagens%20chat/buscar_usuarios_screen.dart';
import 'package:uno/mensagens%20chat/chat_requests_screen.dart';
import 'package:uno/messages/hat_messages_screen.dart';
import 'package:uno/services/chat_service.dart';
import 'package:uno/services/message_notification_service.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class MensagensScreen extends StatefulWidget {
  const MensagensScreen({super.key});

  @override
  State<MensagensScreen> createState() => _MensagensScreenState();
}

class _MensagensScreenState extends State<MensagensScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isChatReady = false;
  bool _isWaiting = true;

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeScreen() async {
    setState(() {
      _isWaiting = true;
    });

    final ready =
        _chatService.isInitialized ||
        await _chatService.initFromStoredUser() ||
        await _chatService.waitForInitialization();

    if (mounted) {
      setState(() {
        _isChatReady = ready;
        _isWaiting = false;
      });

      if (!ready) {
        debugPrint('❌ ChatService não inicializado');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro ao inicializar chat. Reinicie o aplicativo.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        await MessageNotificationService().startListening();
        debugPrint('✅ ChatService pronto no MensagensScreen');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isChatReady)
            StreamBuilder(
              stream: _chatService.getPendingChatRequests(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return Stack(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.person_add,
                        color: Color(0xFF1F294E),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ChatRequestsScreen(),
                          ),
                        );
                      },
                    ),
                    if (count > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 12,
                            minHeight: 12,
                          ),
                          child: Text(
                            '$count',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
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
      floatingActionButton: _isChatReady
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SearchUsersScreen(),
                  ),
                );
              },
              backgroundColor: const Color(0xFF1F294E),
              child: const Icon(Icons.chat, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_isWaiting) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF1F294E)),
            SizedBox(height: 16),
            Text('Inicializando chat...'),
          ],
        ),
      );
    }

    if (!_isChatReady) {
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
              'Tente reiniciar o aplicativo',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _initializeScreen,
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
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF1F294E)),
          );
        }

        final conversas = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return _chatService.isConversationForCurrentUser(data);
        }).toList();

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
            final currentUid = _chatService.getCurrentFirebaseUid();

            String outroNome = '';
            for (var entry in participantesNomes.entries) {
              if (entry.key != currentUid) {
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
    final currentUid = _chatService.getCurrentFirebaseUid();

    String outroNome = 'Usuário';
    for (var entry in participantesNomes.entries) {
      if (entry.key != currentUid) {
        outroNome = entry.value;
        break;
      }
    }

    final ultimaMensagem = data['ultima_mensagem'] ?? 'Nenhuma mensagem';
    final ultimaAtualizacao = data['ultima_atualizacao'] as Timestamp?;
    String horario = _chatService.formatTimestamp(ultimaAtualizacao);

    return FutureBuilder<int>(
      future: _chatService.getUnreadCount(conversaDoc.id),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return InkWell(
          onTap: () async {
            await _chatService.markMessagesAsRead(conversaDoc.id);
            if (!context.mounted) return;

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatMessagesScreen(
                  conversaId: conversaDoc.id,
                  nomeContato: outroNome,
                ),
              ),
            );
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
                    errorBuilder: (context, error, stackTrace) => CircleAvatar(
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
            'Inicie uma nova conversa clicando no botão +',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
