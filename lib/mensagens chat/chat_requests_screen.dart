import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/services/chat_service.dart';

class ChatRequestsScreen extends StatefulWidget {
  const ChatRequestsScreen({super.key});

  @override
  State<ChatRequestsScreen> createState() => _ChatRequestsScreenState();
}

class _ChatRequestsScreenState extends State<ChatRequestsScreen>
    with SingleTickerProviderStateMixin {
  final ChatService _chatService = ChatService();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<String> _buscarNomeUsuario(
    Map<String, dynamic> data,
    bool sent,
  ) async {
    final backendId = sent
        ? data['destinatario_backend_id']?.toString() ?? ''
        : data['remetente_backend_id']?.toString() ?? '';
    final fallback = sent
        ? data['destinatario_nome']?.toString() ?? 'Usuário'
        : data['remetente_nome']?.toString() ?? 'Usuário';

    if (backendId.isEmpty) return fallback;

    final nome = await _chatService.getUserNameByBackendId(backendId);
    if (nome.trim().isEmpty || nome == 'Usuário') return fallback;
    return nome;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Pedidos',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF1F294E),
          unselectedLabelColor: Colors.grey[600],
          indicatorColor: const Color(0xFF1F294E),
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Recebidos'),
            Tab(text: 'Enviados'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _RequestsList(
            stream: _chatService.getPendingChatRequests(),
            sent: false,
            emptyTitle: 'Nenhum pedido recebido',
            emptySubtitle: 'Quando alguém solicitar conversa, aparecerá aqui.',
            nameResolver: _buscarNomeUsuario,
            cardBuilder: _buildReceivedRequestCard,
          ),
          _RequestsList(
            stream: _chatService.getSentPendingChatRequests(),
            sent: true,
            emptyTitle: 'Nenhum pedido enviado',
            emptySubtitle:
                'Os pedidos que ainda aguardam aceitação aparecerão aqui.',
            nameResolver: _buscarNomeUsuario,
            cardBuilder: _buildSentRequestCard,
          ),
        ],
      ),
    );
  }

  Widget _buildReceivedRequestCard(
    String requestId,
    Map<String, dynamic> data,
    String nomeUsuario,
  ) {
    return _RequestCardShell(
      nomeUsuario: nomeUsuario,
      subtitle: 'Quer iniciar uma conversa consigo',
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final declined = await _chatService.declineChatRequest(
                    requestId,
                  );

                  if (declined && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pedido recusado')),
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Recusar',
                  style: GoogleFonts.poppins(color: Colors.red),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () async {
                  final conversaId = await _chatService.acceptChatRequest(
                    requestId,
                  );

                  if (conversaId != null && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pedido aceite!')),
                    );
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F294E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Aceitar',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSentRequestCard(
    String requestId,
    Map<String, dynamic> data,
    String nomeUsuario,
  ) {
    return _RequestCardShell(
      nomeUsuario: nomeUsuario,
      subtitle: 'A aguardar aceitação',
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1F294E).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Pedido pendente',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F294E),
            ),
          ),
        ),
      ],
    );
  }
}

class _RequestsList extends StatelessWidget {
  final Stream<QuerySnapshot> stream;
  final bool sent;
  final String emptyTitle;
  final String emptySubtitle;
  final Future<String> Function(Map<String, dynamic> data, bool sent)
  nameResolver;
  final Widget Function(
    String requestId,
    Map<String, dynamic> data,
    String nomeUsuario,
  )
  cardBuilder;

  const _RequestsList({
    required this.stream,
    required this.sent,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.nameResolver,
    required this.cardBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Erro: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF1F294E)),
          );
        }

        final requests = snapshot.data!.docs;
        if (requests.isEmpty) {
          return _EmptyRequestsState(
            title: emptyTitle,
            subtitle: emptySubtitle,
          );
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            final data = request.data() as Map<String, dynamic>;

            return FutureBuilder<String>(
              future: nameResolver(data, sent),
              builder: (context, snapshot) {
                final fallback = sent
                    ? data['destinatario_nome']?.toString() ?? 'Usuário'
                    : data['remetente_nome']?.toString() ?? 'Usuário';
                final nomeUsuario = snapshot.data ?? fallback;
                return cardBuilder(request.id, data, nomeUsuario);
              },
            );
          },
        );
      },
    );
  }
}

class _RequestCardShell extends StatelessWidget {
  final String nomeUsuario;
  final String subtitle;
  final List<Widget> children;

  const _RequestCardShell({
    required this.nomeUsuario,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final inicial = nomeUsuario.isNotEmpty ? nomeUsuario[0].toUpperCase() : '?';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[300]!, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFF1F294E),
                  child: Text(
                    inicial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nomeUsuario,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1F294E),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _EmptyRequestsState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyRequestsState({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              subtitle,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
