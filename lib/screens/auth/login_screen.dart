import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/core/api/auth_manager.dart';
import 'package:uno/widgets/utilis/localfiles.dart';
import 'package:uno/widgets/bottom_nav_bar.dart';
import 'package:uno/screens/auth/signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _isEmailFocused = false;
  bool _isPasswordFocused = false;

  // Gerenciador de autenticação
  final AuthManager _authManager = AuthManager();

  @override
  void initState() {
    super.initState();
    _emailFocusNode.addListener(() {
      setState(() {
        _isEmailFocused = _emailFocusNode.hasFocus;
      });
    });
    _passwordFocusNode.addListener(() {
      setState(() {
        _isPasswordFocused = _passwordFocusNode.hasFocus;
      });
    });

    // DEBUG: Verificar se já existe token salvo
    _checkExistingToken();
  }

  // Método para debug - verificar token existente
  Future<void> _checkExistingToken() async {
    final token = await _authManager.getToken();
    debugPrint(
      '🔍 LoginScreen: Token existente ao abrir tela: ${token != null ? "SIM (${token.substring(0, token.length > 20 ? 20 : token.length)}...)" : "NÃO"}',
    );
  }

  // Preencer com credenciais de teste
  void _fillTestCredentials() {
    setState(() {
      _emailController.text = 'teste@teste.com';
      _passwordController.text = 'Teste01';
      _errorMessage = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Credenciais de teste preenchidas'),
        duration: Duration(seconds: 1),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Mostrar dialog de email não verificado
  void _showEmailVerificationDialog(String email) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.email_outlined, color: Colors.orange[700], size: 28),
            const SizedBox(width: 12),
            const Text(
              'Verifique seu email',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enviamos um link de verificação para:',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                email,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '📧 Clique no link recebido por email para ativar sua conta.\n\n'
              'Após verificar, volte e faça login novamente.',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Limpar campos
              _emailController.clear();
              _passwordController.clear();
            },
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  // Método para fazer login
  Future<void> _handleLogin() async {
    // Validação dos campos
    if (_emailController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, insira o seu email';
      });
      return;
    }

    if (_passwordController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, insira a sua senha';
      });
      return;
    }

    if (_passwordController.text.length < 6) {
      setState(() {
        _errorMessage = 'A senha deve ter no mínimo 6 caracteres';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint(
        '🚀 LoginScreen: Tentando login com: ${_emailController.text.trim()}',
      );

      final response = await _authManager.login(
        identifier: _emailController.text.trim(),
        password: _passwordController.text,
      );

      debugPrint('📦 LoginScreen: Resposta do login: $response');

      // VERIFICAR SE EMAIL NÃO ESTÁ VERIFICADO
      if (response.containsKey('email_not_verified') &&
          response['email_not_verified'] == true) {
        debugPrint('⚠️ LoginScreen: Email não verificado!');

        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          _showEmailVerificationDialog(_emailController.text.trim());
        }
        return;
      }

      // Verificar se o token foi salvo (login normal)
      final token = await _authManager.getToken();
      debugPrint(
        '🔑 LoginScreen: Token após login: ${token != null ? "SIM (${token.length} caracteres)" : "NÃO"}',
      );

      if (token != null && token.isNotEmpty) {
        debugPrint('✅ LoginScreen: Token salvo com sucesso!');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Login realizado com sucesso!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          // Navegar para Home
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const BottomNavBar()),
          );
        }
      } else {
        debugPrint('❌ LoginScreen: Token NÃO foi salvo!');
        setState(() {
          _errorMessage = 'Erro ao salvar token de autenticação';
          _isLoading = false;
        });
      }
    } on TokenExpiredException catch (e) {
      debugPrint('❌ LoginScreen: TokenExpiredException - ${e.message}');
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } on ValidationException catch (e) {
      debugPrint('❌ LoginScreen: ValidationException - ${e.errors}');
      setState(() {
        _errorMessage = _formatValidationErrors(e.errors);
        _isLoading = false;
      });
    } on ApiException catch (e) {
      debugPrint(
        '❌ LoginScreen: ApiException - ${e.message} (Status: ${e.statusCode})',
      );
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ LoginScreen: Erro inesperado - $e');
      setState(() {
        _errorMessage = 'Erro inesperado. Tente novamente.';
        _isLoading = false;
      });
    }
  }

  // Formatar mensagens de erro de validação
  String _formatValidationErrors(Map<String, dynamic> errors) {
    final messages = <String>[];
    errors.forEach((field, fieldErrors) {
      if (fieldErrors is List) {
        messages.addAll(fieldErrors.cast<String>());
      } else {
        messages.add(fieldErrors.toString());
      }
    });
    return messages.join('\n');
  }

  // Método para recuperar senha
  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      setState(() {
        _errorMessage = 'Digite seu email para recuperar a senha';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📧 LoginScreen: Enviando recuperação de senha para: $email');

      await _authManager.apiService.forgotPassword(email: email);

      debugPrint('✅ LoginScreen: Email de recuperação enviado com sucesso');

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Email enviado!'),
            content: Text(
              'Enviamos um link de recuperação de senha para $email',
              style: GoogleFonts.poppins(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'OK',
                  style: GoogleFonts.poppins(color: const Color(0xFF1F294E)),
                ),
              ),
            ],
          ),
        );
      }
    } on ApiException catch (e) {
      debugPrint('❌ LoginScreen: Erro ao enviar email - ${e.message}');
      setState(() {
        _errorMessage = e.message;
      });
    } catch (e) {
      debugPrint('❌ LoginScreen: Erro inesperado - $e');
      setState(() {
        _errorMessage = 'Erro ao enviar email de recuperação';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),

                      // Logo
                      Image.asset(
                        Localfiles.logo2,
                        width: 150,
                        height: 150,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.image_not_supported,
                            size: 100,
                            color: Color(0xFF1A237E),
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      // Formulário de Login
                      Container(
                        width: MediaQuery.of(context).size.width * 0.90,
                        constraints: const BoxConstraints(maxWidth: 400),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1.5,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Entrar',
                                style: GoogleFonts.poppins(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1F294E),
                                ),
                              ),

                              const SizedBox(height: 24),

                              // Mensagem de erro (se houver)
                              if (_errorMessage != null)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.red.shade200,
                                    ),
                                  ),
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.vertical,
                                    child: Text(
                                      _errorMessage!,
                                      style: GoogleFonts.poppins(
                                        color: Colors.red.shade700,
                                        fontSize: 13,
                                        height: 1.4,
                                      ),
                                      textAlign: TextAlign.left,
                                    ),
                                  ),
                                ),

                              // Campo de Email
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Email',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF333333),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Stack(
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: _isEmailFocused
                                                  ? Colors.transparent
                                                  : Colors.grey[300]!,
                                              width: 1,
                                            ),
                                          ),
                                          child: TextField(
                                            focusNode: _emailFocusNode,
                                            controller: _emailController,
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            enabled: !_isLoading,
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                            ),
                                            decoration: const InputDecoration(
                                              hintText: 'seu@email.com',
                                              hintStyle: TextStyle(
                                                color: Color(0xFFBDBDBD),
                                                fontSize: 13,
                                              ),
                                              border: InputBorder.none,
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 16,
                                                  ),
                                              isDense: true,
                                            ),
                                          ),
                                        ),
                                        if (_isEmailFocused)
                                          Positioned.fill(
                                            child: CustomPaint(
                                              painter: DashedBorderPainter(
                                                color: const Color(0xFFCE93D8),
                                                strokeWidth: 2,
                                                dashPattern: const [6, 4],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              // Campo de Senha
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Senha',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF333333),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Stack(
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: _isPasswordFocused
                                                  ? Colors.transparent
                                                  : Colors.grey[300]!,
                                              width: 1,
                                            ),
                                          ),
                                          child: TextField(
                                            focusNode: _passwordFocusNode,
                                            controller: _passwordController,
                                            obscureText: _obscurePassword,
                                            enabled: !_isLoading,
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: '••••••••',
                                              hintStyle: const TextStyle(
                                                color: Color(0xFFBDBDBD),
                                                fontSize: 13,
                                              ),
                                              border: InputBorder.none,
                                              suffixIcon: IconButton(
                                                icon: _obscurePassword
                                                    ? Image.asset(
                                                        Localfiles.eye,
                                                        width: 20,
                                                        height: 20,
                                                        color: Colors.grey[500],
                                                        errorBuilder:
                                                            (
                                                              context,
                                                              error,
                                                              stackTrace,
                                                            ) {
                                                              return Icon(
                                                                Icons
                                                                    .visibility_off,
                                                                color: Colors
                                                                    .grey[500],
                                                                size: 20,
                                                              );
                                                            },
                                                      )
                                                    : const Icon(
                                                        Icons.visibility,
                                                        color: Colors.grey,
                                                        size: 20,
                                                      ),
                                                onPressed: () {
                                                  setState(() {
                                                    _obscurePassword =
                                                        !_obscurePassword;
                                                  });
                                                },
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 16,
                                                  ),
                                              isDense: true,
                                            ),
                                          ),
                                        ),
                                        if (_isPasswordFocused)
                                          Positioned.fill(
                                            child: CustomPaint(
                                              painter: DashedBorderPainter(
                                                color: const Color(0xFFCE93D8),
                                                strokeWidth: 2,
                                                dashPattern: const [6, 4],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // Esqueceu a senha + Teste
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  GestureDetector(
                                    onTap: _isLoading
                                        ? null
                                        : _fillTestCredentials,
                                    child: Text(
                                      '🧪 Teste',
                                      style: GoogleFonts.poppins(
                                        color: _isLoading
                                            ? Colors.grey[400]
                                            : Colors.blue[600],
                                        fontSize: 12,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _isLoading
                                        ? null
                                        : _handleForgotPassword,
                                    child: Text(
                                      'Esqueceu a senha?',
                                      style: GoogleFonts.poppins(
                                        color: _isLoading
                                            ? Colors.grey[400]
                                            : Colors.grey[600],
                                        fontSize: 12,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 32),

                              // Botão Entrar
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1F294E),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 24,
                                          width: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Entrar',
                                              style: GoogleFonts.poppins(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.arrow_forward,
                                              size: 30,
                                              weight: 800,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Criar conta
                      GestureDetector(
                        onTap: _isLoading
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const SignupScreen(),
                                  ),
                                );
                              },
                        child: Text(
                          'Ainda não tem conta? Criar',
                          style: GoogleFonts.poppins(
                            color: _isLoading
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontSize: 13,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Precisa de ajuda
                      GestureDetector(
                        onTap: _isLoading ? null : () {},
                        child: Text(
                          'Precisa de ajuda?',
                          style: GoogleFonts.poppins(
                            color: _isLoading
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontSize: 13,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: () {
          Navigator.pushNamed(context, '/debug');
        },
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.bug_report, size: 20),
      ),
    );
  }
}

// Painter para borda tracejada
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;

  DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashPattern,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    double startX = 0;
    double startY = 0;
    double endX = size.width;
    double endY = size.height;

    // Top border
    double x = startX;
    while (x < endX) {
      final segmentEnd = (x + dashPattern[0]) > endX
          ? endX
          : x + dashPattern[0];
      canvas.drawLine(Offset(x, startY), Offset(segmentEnd, startY), paint);
      x += dashPattern[0] + dashPattern[1];
    }

    // Right border
    double y = startY;
    while (y < endY) {
      final segmentEnd = (y + dashPattern[0]) > endY
          ? endY
          : y + dashPattern[0];
      canvas.drawLine(Offset(endX, y), Offset(endX, segmentEnd), paint);
      y += dashPattern[0] + dashPattern[1];
    }

    // Bottom border
    x = startX;
    while (x < endX) {
      final segmentEnd = (x + dashPattern[0]) > endX
          ? endX
          : x + dashPattern[0];
      canvas.drawLine(Offset(x, endY), Offset(segmentEnd, endY), paint);
      x += dashPattern[0] + dashPattern[1];
    }

    // Left border
    y = startY;
    while (y < endY) {
      final segmentEnd = (y + dashPattern[0]) > endY
          ? endY
          : y + dashPattern[0];
      canvas.drawLine(Offset(startX, y), Offset(startX, segmentEnd), paint);
      y += dashPattern[0] + dashPattern[1];
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
