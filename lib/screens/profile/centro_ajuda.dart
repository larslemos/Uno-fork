import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/screens/profile/feedback_screen.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class CentroAjuda extends StatelessWidget {
  const CentroAjuda({super.key});

  static const String _supportEmail = 'Contacto@dondzalandia.co.mz';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 251, 247, 239),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Centro de Ajuda',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // Texto grande
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Encontre abaixo algumas dúvidas frequentes',
                  style: GoogleFonts.poppins(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F294E),
                    height: 1.1, // 👈 diminui o espaço entre linhas
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Imagem de ajuda
              Center(
                child: Image.asset(
                  Localfiles.help,
                  width: 150,
                  height: 150,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.help_outline,
                        size: 80,
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Lista de perguntas (sem widget branco)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildQuestionTile(
                      question: 'O que é a Dondzalândia?',
                      onTap: () {
                        _showAnswerDialog(
                          context,
                          'O que é a Dondzalândia?',
                          'A Dondzalândia é uma plataforma educacional...',
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildQuestionTile(
                      question: 'Esqueci a minha senha de acesso',
                      onTap: () {
                        _showAnswerDialog(
                          context,
                          'Esqueci a minha senha de acesso',
                          'Para recuperar a sua senha, clique em "Esqueceu a senha?" na tela de login...',
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildQuestionTile(
                      question: 'O que é a Triagem Universal?',
                      onTap: () {
                        _showAnswerDialog(
                          context,
                          'O que é a Triagem Universal?',
                          'A Triagem Universal é um processo de avaliação inicial...',
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildQuestionTile(
                      question: 'O que é a Avaliação Dirigida?',
                      onTap: () {
                        _showAnswerDialog(
                          context,
                          'O que é a Avaliação Dirigida?',
                          'A Avaliação Dirigida é uma avaliação mais aprofundada...',
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildQuestionTile(
                      question: 'Para que serve a anamnese?',
                      onTap: () {
                        _showAnswerDialog(
                          context,
                          'Para que serve a anamnese?',
                          'A anamnese serve para coletar informações importantes...',
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildQuestionTile(
                      question: 'Onde posso encontrar apoio adicional?',
                      onTap: () {
                        _showAnswerDialog(
                          context,
                          'Onde posso encontrar apoio adicional?',
                          'Você pode encontrar apoio adicional através do nosso suporte...',
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 150),

              // Fale com a nossa equipa
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _showContactDialog(context);
                      },
                      child: Text(
                        'Fale com a nossa equipa',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1F294E),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Image.asset(
                      Localfiles.boneco,
                      width: 50,
                      height: 50,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.support_agent,
                          size: 30,
                          color: Color(0xFF1F294E),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionTile({
    required String question,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.circle, size: 8, color: Color(0xFF1F294E)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              question,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1F294E),
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAnswerDialog(BuildContext context, String question, String answer) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            question,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F294E),
            ),
          ),
          content: Text(
            answer,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700]),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Fechar',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F294E),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showContactDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            'Fale com a nossa equipa',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F294E),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Email: $_supportEmail',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'WhatsApp: +258 84 123 4567',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Horário: Segunda a Sexta, 8h às 17h',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FeedbackScreen(
                      title: 'Enviar email',
                      heading: 'Fale com a nossa equipa',
                      description:
                          'Escreva a sua dúvida ou pedido de ajuda. A mensagem será enviada para a nossa equipa por email.',
                      subject: 'Pedido de ajuda - UNO',
                      hintText: 'Descreva aqui o que precisa...',
                    ),
                  ),
                );
              },
              child: Text(
                'Enviar email',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F294E),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Fechar',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F294E),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
