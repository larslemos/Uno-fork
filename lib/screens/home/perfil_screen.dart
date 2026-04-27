import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/screens/profile/help.dart';
import 'package:uno/widgets/utilis/localfiles.dart';
import 'package:uno/screens/profile/account.dart';
import 'package:uno/screens/profile/notifications.dart';
import 'package:uno/screens/profile/centro_ajuda.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  void _navigateToScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 40),

              // Imagem de perfil
              Center(
                child: Image.asset(
                  Localfiles.perfil,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey,
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 60,
                        color: Colors.white,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Nome da pessoa
              Text(
                'Vlad Nguila',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 30),

              // Primeiro widget branco - Conta, Notificações, Conversas
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[300]!, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildOptionTileWithImage(
                      imagePath: Localfiles.profile,
                      title: 'Conta',
                      onTap: () {
                        _navigateToScreen(const Account());
                      },
                    ),
                    _buildDivider(),
                    _buildOptionTileWithImage(
                      imagePath: Localfiles.bell,
                      title: 'Notificações',
                      onTap: () {
                        _navigateToScreen(const Notifications());
                      },
                    ),
                    _buildDivider(),
                    _buildOptionTileWithImage(
                      imagePath: Localfiles.chat,
                      title: 'Conversas',
                      onTap: () {
                        _navigateToScreen(
                          _PlaceholderScreen(title: 'Conversas'),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Segundo widget branco - Ajuda e Convidar
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[300]!, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildOptionTileWithImage(
                      imagePath: Localfiles.ajuda,
                      title: 'Ajuda',
                      onTap: () {
                        _navigateToScreen(const HelpScreen());
                      },
                    ),
                    _buildDivider(),
                    _buildOptionTileWithImage(
                      imagePath: Localfiles.ppl,
                      title: 'Convidar amigo ou familiar',
                      onTap: () {
                        _showShareDialog();
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Terceiro widget - Mais sobre Dondzalandia
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[300]!, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Título
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Mais sobre Dondzalandia',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1F294E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildDivider(),

                    // Dondza Hub e Quiz lado a lado
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          // Dondza Hub
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                _navigateToScreen(
                                  _PlaceholderScreen(title: 'Dondza Hub'),
                                );
                              },
                              child: Row(
                                children: [
                                  Image.asset(
                                    Localfiles.ajuda,
                                    width: 24,
                                    height: 24,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        Icons.image_not_supported,
                                        size: 24,
                                        color: const Color(0xFF1F294E),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Dondza Hub',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF333333),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Dondza Quiz
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                _navigateToScreen(
                                  _PlaceholderScreen(title: 'Dondza Quiz'),
                                );
                              },
                              child: Row(
                                children: [
                                  Image.asset(
                                    Localfiles.ajuda,
                                    width: 24,
                                    height: 24,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        Icons.image_not_supported,
                                        size: 24,
                                        color: const Color(0xFF1F294E),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Dondza Quiz',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF333333),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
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

  void _showShareDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            'Convidar amigo ou familiar',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F294E),
            ),
          ),
          content: Text(
            'Compartilhe o link de download do aplicativo com seus amigos e familiares!',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700]),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Cancelar',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Link copiado! Compartilhe com seus amigos'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F294E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Compartilhar',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildOptionTileWithImage({
    required String imagePath,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Image.asset(
        imagePath,
        width: 24,
        height: 24,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            Icons.image_not_supported,
            size: 24,
            color: const Color(0xFF1F294E),
          );
        },
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF333333),
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: Colors.grey,
        size: 14,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      dense: true,
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      color: Colors.grey[200],
      indent: 16,
      endIndent: 16,
    );
  }
}

// Tela temporária para placeholders
class _PlaceholderScreen extends StatelessWidget {
  final String title;

  const _PlaceholderScreen({required this.title});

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
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: Text(
          'Tela: $title',
          style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600]),
        ),
      ),
    );
  }
}
