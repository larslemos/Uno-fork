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
      // Sem Container branco em volta, apenas o conteúdo
      onTap: () {},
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
