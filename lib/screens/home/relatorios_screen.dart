import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class RelatoriosScreen extends StatefulWidget {
  const RelatoriosScreen({super.key});

  @override
  State<RelatoriosScreen> createState() => _RelatoriosScreenState();
}

class _RelatoriosScreenState extends State<RelatoriosScreen> {
  // Lista de dados (Mock)
  final List<EducandoRelatorio> _educandos = [
    EducandoRelatorio(nome: 'Vlad Nguila', ultimaAtualizacao: 'há 2 dias'),
    EducandoRelatorio(nome: 'Denilson Tech', ultimaAtualizacao: 'há 2 dias'),
    EducandoRelatorio(nome: 'Maria Silva', ultimaAtualizacao: 'há 5 dias'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Cor de fundo levemente areia/creme conforme seu original
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Relatórios',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1F294E),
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
              Expanded(
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: _educandos.length,
                  itemBuilder: (context, index) {
                    return _buildEducandoCard(_educandos[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEducandoCard(EducandoRelatorio educando) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Carregando relatórios de ${educando.nome}...'),
            backgroundColor: const Color.fromARGB(255, 31, 42, 68),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color.fromARGB(150, 255, 244, 220), // Leve transparência
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color.fromARGB(222, 182, 181, 181).withOpacity(0.5),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Container da Foto/Ícone
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.orange.withOpacity(0.2)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Image.asset(
                    Localfiles.perfil,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.person,
                      size: 30,
                      color: Color.fromARGB(255, 31, 42, 68),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16), // Espaço exato entre a foto e o texto
              // Coluna de Texto ao lado da imagem
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      educando.nome,
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F294E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Última atualização: ${educando.ultimaAtualizacao}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              // Ícone decorativo na direita
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EducandoRelatorio {
  final String nome;
  final String ultimaAtualizacao;

  EducandoRelatorio({required this.nome, required this.ultimaAtualizacao});
}
