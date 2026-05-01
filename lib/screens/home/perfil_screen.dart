import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/screens/profile/help.dart';
import 'package:uno/widgets/utilis/localfiles.dart';
import 'package:uno/screens/profile/account.dart';
import 'package:uno/screens/profile/notifications.dart';
import 'package:uno/screens/auth/login_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isLoggingOut = false;
  String? _errorMessage;

  // Dados do usuário
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _personData;
  String _userName = 'Carregando...';
  String _userEmail = '';
  String _userPhone = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Carregar dados do usuário da API
  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.getMe();

      if (response.containsKey('data')) {
        final data = response['data'];

        setState(() {
          _userData = data['user'];
          _personData = data['person'];

          // Extrair nome do usuário
          if (_personData != null && _personData!.containsKey('full_name')) {
            _userName = _personData!['full_name'] ?? 'Usuário';
          } else if (_userData != null && _userData!.containsKey('name')) {
            _userName = _userData!['name'] ?? 'Usuário';
          } else {
            _userName = 'Usuário';
          }

          // Extrair email
          if (_userData != null && _userData!.containsKey('email')) {
            _userEmail = _userData!['email'] ?? '';
          }

          // Extrair telefone
          if (_personData != null && _personData!.containsKey('phone')) {
            _userPhone = _personData!['phone'] ?? '';
          }

          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Erro ao carregar dados do perfil';
          _isLoading = false;
        });
      }
    } on ApiException catch (e) {
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });

      // Se não autenticado, redirecionar para login
      if (e.statusCode == 401) {
        _redirectToLogin();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro inesperado ao carregar perfil';
        _isLoading = false;
      });
    }
  }

  // Função para abrir links externos
  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'Não foi possível abrir o link: $url';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao abrir link: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Redirecionar para tela de login
  void _redirectToLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void _navigateToScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      body: SafeArea(
        child: _isLoggingOut
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadUserData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),

                      // Estado de Carregamento
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.all(50),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_errorMessage != null)
                        _buildErrorWidget()
                      else
                        Column(
                          children: [
                            // Imagem de perfil - APENAS A IMAGEM, SEM BOTÃO DE EDITAR
                            Center(
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,

                                  image: const DecorationImage(
                                    image: AssetImage(Localfiles.perfil),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                child: (_userData == null || _userData!.isEmpty)
                                    ? const Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Nome da pessoa (vindo da API)
                            Text(
                              _userName,
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Email (vindo da API)
                            if (_userEmail.isNotEmpty)
                              Text(
                                _userEmail,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.grey[600],
                                ),
                              ),

                            // Telefone (vindo da API)
                            if (_userPhone.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _userPhone,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 30),

                            // Primeiro widget - Conta, Notificações, Conversas
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 1.5,
                                ),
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

                            // Segundo widget - Ajuda e Convidar
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 1.5,
                                ),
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
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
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
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () {
                                              // Abrir link do Dondza Hub
                                              _launchUrl(
                                                'https://www.dondzahub.com/contact',
                                              );
                                            },
                                            child: Row(
                                              children: [
                                                Image.asset(
                                                  Localfiles.ajuda,
                                                  width: 24,
                                                  height: 24,
                                                  errorBuilder:
                                                      (
                                                        context,
                                                        error,
                                                        stackTrace,
                                                      ) {
                                                        return Icon(
                                                          Icons
                                                              .image_not_supported,
                                                          size: 24,
                                                          color: const Color(
                                                            0xFF1F294E,
                                                          ),
                                                        );
                                                      },
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    'Dondza Hub',
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: const Color(
                                                        0xFF333333,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () {
                                              // Abrir link do Dondza Quiz na Play Store
                                              _launchUrl(
                                                'https://play.google.com/store/apps/details?id=com.TivaneGameStudio.DondzalandiaQuiz&pcampaignid=web_share',
                                              );
                                            },
                                            child: Row(
                                              children: [
                                                Image.asset(
                                                  Localfiles.ajuda,
                                                  width: 24,
                                                  height: 24,
                                                  errorBuilder:
                                                      (
                                                        context,
                                                        error,
                                                        stackTrace,
                                                      ) {
                                                        return Icon(
                                                          Icons
                                                              .image_not_supported,
                                                          size: 24,
                                                          color: const Color(
                                                            0xFF1F294E,
                                                          ),
                                                        );
                                                      },
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    'Dondza Quiz',
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: const Color(
                                                        0xFF333333,
                                                      ),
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

                            const SizedBox(height: 20),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Column(
      children: [
        const SizedBox(height: 100),
        const Icon(Icons.error_outline, size: 64, color: Colors.red),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 16, color: Colors.red),
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _loadUserData,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1F294E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: Text(
            'Tentar novamente',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      ],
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
