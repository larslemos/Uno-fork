import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

// --- MODELO DE DADOS ---
class Conversa {
  final String nome;
  final String ultimaMensagem;
  final String horario;
  final bool temNotificacao;
  final int numeroNotificacoes;

  Conversa({
    required this.nome,
    required this.ultimaMensagem,
    required this.horario,
    this.temNotificacao = false,
    this.numeroNotificacoes = 0,
  });
}

// --- MODELO DE MENSAGEM ---
class Message {
  final String text;
  final bool isMe;
  final String time;
  final bool isAudio;
  final bool isImage;

  Message({
    required this.text,
    required this.isMe,
    required this.time,
    this.isAudio = false,
    this.isImage = false,
  });
}

// --- DADOS EXTERNOS ---
final List<Conversa> listaConversasConstantes = [
  Conversa(
    nome: 'Vlad Nguila',
    ultimaMensagem: 'Boa tarde, Tudo bem??',
    horario: '14:30',
    temNotificacao: true,
    numeroNotificacoes: 2,
  ),
  Conversa(
    nome: 'Denilson Tech',
    ultimaMensagem: 'Boa tarde, Tudo bem??',
    horario: '13:45',
    temNotificacao: false,
    numeroNotificacoes: 0,
  ),
  Conversa(
    nome: 'Maria Silva',
    ultimaMensagem: 'Boa tarde, Tudo bem??',
    horario: '12:15',
    temNotificacao: true,
    numeroNotificacoes: 1,
  ),
  Conversa(
    nome: 'João Santos',
    ultimaMensagem: 'Boa tarde, Tudo bem??',
    horario: '10:00',
    temNotificacao: false,
    numeroNotificacoes: 0,
  ),
];

// --- TELA DE MENSAGENS ---
class MensagensScreen extends StatefulWidget {
  const MensagensScreen({super.key});

  @override
  State<MensagensScreen> createState() => _MensagensScreenState();
}

class _MensagensScreenState extends State<MensagensScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<Conversa> get _conversasFiltradas {
    if (_searchQuery.isEmpty) return listaConversasConstantes;
    return listaConversasConstantes
        .where(
          (conversa) =>
              conversa.nome.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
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

              // 1. SEARCH BAR (COM CONTAINER BRANCO)
              _buildSearchBar(),

              const SizedBox(height: 24),

              // 2. LISTA (SEM CONTAINER NOS CARDS)
              Expanded(
                child: _conversasFiltradas.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _conversasFiltradas.length,
                        itemBuilder: (context, index) =>
                            _buildCleanConversaCard(_conversasFiltradas[index]),
                      ),
              ),
            ],
          ),
        ),
      ),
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

  Widget _buildCleanConversaCard(Conversa conversa) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatMessages(nomeContato: conversa.nome),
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
                errorBuilder: (_, __, ___) =>
                    CircleAvatar(radius: 28, backgroundColor: Colors.grey[300]),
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
                        conversa.nome,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1F294E),
                        ),
                      ),
                      Text(
                        conversa.horario,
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
                          conversa.ultimaMensagem,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: conversa.temNotificacao
                                ? Colors.black
                                : Colors.grey[600],
                            fontWeight: conversa.temNotificacao
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (conversa.temNotificacao)
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color(0xFF1F294E),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${conversa.numeroNotificacoes}',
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
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text(
        'Nenhuma conversa encontrada',
        style: GoogleFonts.poppins(color: Colors.grey),
      ),
    );
  }
}

// --- TELA DE CHAT ---
class ChatMessages extends StatefulWidget {
  final String nomeContato;

  const ChatMessages({super.key, required this.nomeContato});

  @override
  State<ChatMessages> createState() => _ChatMessagesState();
}

class _ChatMessagesState extends State<ChatMessages> {
  final TextEditingController _messageController = TextEditingController();
  final List<Message> _messages = [
    Message(text: "Boa tarde, Tudo bem??", isMe: false, time: "14:30"),
    Message(text: "Tudo sim e você?", isMe: true, time: "14:31"),
    Message(text: "Estou bem, obrigado!", isMe: false, time: "14:32"),
    Message(text: "Que bom! Vamos marcar algo?", isMe: true, time: "14:33"),
  ];

  bool _isRecordingAudio = false;

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    setState(() {
      _messages.add(
        Message(
          text: _messageController.text,
          isMe: true,
          time: _getCurrentTime(),
        ),
      );
      _messageController.clear();
    });
  }

  void _sendAudioMessage() {
    setState(() {
      _messages.add(
        Message(
          text: "Áudio de voz",
          isMe: true,
          time: _getCurrentTime(),
          isAudio: true,
        ),
      );
    });
  }

  void _sendImageMessage() {
    setState(() {
      _messages.add(
        Message(
          text: "Imagem enviada",
          isMe: true,
          time: _getCurrentTime(),
          isImage: true,
        ),
      );
    });
  }

  String _getCurrentTime() {
    final now = DateTime.now();
    return "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239), // Creme
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.nomeContato,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1F294E)),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              reverse: false,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildMessageBubble(message);
              },
            ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: message.isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: message.isMe
                    ? const Color(0xFF1F294E) // Azul escuro
                    : Colors.white, // Branco para quem recebeu
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(message.isMe ? 20 : 4),
                  bottomRight: Radius.circular(message.isMe ? 4 : 20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.isAudio)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow,
                          color: message.isMe
                              ? Colors.white
                              : const Color(0xFF1F294E),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            message.text,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: message.isMe
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                          ),
                        ),
                        Text(
                          "0:12",
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: message.isMe
                                ? Colors.white70
                                : Colors.grey[600],
                          ),
                        ),
                      ],
                    )
                  else if (message.isImage)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 200,
                          height: 150,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.image,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          message.text,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: message.isMe
                                ? Colors.white70
                                : Colors.grey[600],
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      message.text,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: message.isMe ? Colors.white : Colors.black87,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    message.time,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: message.isMe ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -2),
            blurRadius: 10,
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: Row(
        children: [
          // Botão de áudio
          GestureDetector(
            onLongPress: () {
              setState(() {
                _isRecordingAudio = true;
              });
              // Simula gravação de áudio
              Future.delayed(const Duration(seconds: 2), () {
                if (_isRecordingAudio) {
                  setState(() {
                    _isRecordingAudio = false;
                  });
                  _sendAudioMessage();
                }
              });
            },
            onLongPressUp: () {
              if (_isRecordingAudio) {
                setState(() {
                  _isRecordingAudio = false;
                });
              }
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: Icon(
                _isRecordingAudio ? Icons.mic : Icons.mic_none,
                color: _isRecordingAudio ? Colors.red : const Color(0xFF1F294E),
                size: 24,
              ),
            ),
          ),

          // Campo de texto
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 251, 247, 239),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  // Botão de galeria dentro do campo de texto
                  GestureDetector(
                    onTap: _sendImageMessage,
                    child: Image.asset(
                      Localfiles.add,
                      width: 24,
                      height: 24,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.add_photo_alternate,
                        color: const Color(0xFF1F294E),
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: GoogleFonts.poppins(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Digite uma mensagem...",
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[400],
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Botão de enviar
          IconButton(
            icon: const Icon(Icons.send, color: Color(0xFF1F294E)),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}
