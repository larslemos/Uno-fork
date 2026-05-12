import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/screens/auth/login_screen.dart';
import 'package:uno/services/chat_service.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();

  bool _obscurePassword = true;
  bool _aceitaTermos = false;
  bool _isLoading = false;
  String? _errorMessage;

  String? _nomeError;
  String? _emailError;
  String? _telefoneError;
  String? _senhaError;
  String? _termosError;

  final FocusNode _nomeFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _telefoneFocusNode = FocusNode();
  final FocusNode _senhaFocusNode = FocusNode();

  bool _isNomeFocused = false;
  bool _isEmailFocused = false;
  bool _isTelefoneFocused = false;
  bool _isSenhaFocused = false;

  // Instância da API
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _nomeFocusNode.addListener(() {
      setState(() {
        _isNomeFocused = _nomeFocusNode.hasFocus;
      });
    });
    _emailFocusNode.addListener(() {
      setState(() {
        _isEmailFocused = _emailFocusNode.hasFocus;
      });
    });
    _telefoneFocusNode.addListener(() {
      setState(() {
        _isTelefoneFocused = _telefoneFocusNode.hasFocus;
      });
    });
    _senhaFocusNode.addListener(() {
      setState(() {
        _isSenhaFocused = _senhaFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _nomeFocusNode.dispose();
    _emailFocusNode.dispose();
    _telefoneFocusNode.dispose();
    _senhaFocusNode.dispose();
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  bool _validarCampos() {
    bool isValid = true;

    setState(() {
      // Validação do Nome
      if (_nomeController.text.trim().isEmpty) {
        _nomeError = 'Por favor, preencha o nome completo';
        isValid = false;
      } else if (_nomeController.text.trim().length < 3) {
        _nomeError = 'Nome deve ter pelo menos 3 caracteres';
        isValid = false;
      } else {
        _nomeError = null;
      }

      // Validação do Email
      if (_emailController.text.trim().isEmpty) {
        _emailError = 'Por favor, preencha o email';
        isValid = false;
      } else if (!_emailController.text.contains('@') ||
          !_emailController.text.contains('.')) {
        _emailError = 'Por favor, insira um email válido';
        isValid = false;
      } else {
        _emailError = null;
      }

      // Validação do Telefone
      if (_telefoneController.text.trim().isEmpty) {
        _telefoneError = 'Por favor, preencha o telefone';
        isValid = false;
      } else if (_telefoneController.text.length < 9) {
        _telefoneError = 'Telefone deve ter pelo menos 9 dígitos';
        isValid = false;
      } else {
        _telefoneError = null;
      }

      // Validação da Senha
      if (_senhaController.text.isEmpty) {
        _senhaError = 'Por favor, preencha a senha';
        isValid = false;
      } else if (_senhaController.text.length < 6) {
        _senhaError = 'A senha deve ter pelo menos 6 caracteres';
        isValid = false;
      } else {
        _senhaError = null;
      }

      // Validação dos Termos
      if (!_aceitaTermos) {
        _termosError = 'Você deve aceitar os termos e condições';
        isValid = false;
      } else {
        _termosError = null;
      }
    });

    return isValid;
  }

  // Mostrar dialog de email não verificado (após registro)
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
              'Após verificar, faça login no app.',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Voltar para tela de login
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F294E),
            ),
            child: const Text('Ir para o Login'),
          ),
        ],
      ),
    );
  }

  // Método para registrar usuário
  Future<void> _registrar() async {
    if (!_validarCampos()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.registerGuardian(
        fullName: _nomeController.text.trim(),
        email: _emailController.text.trim(),
        password: _senhaController.text,
        phone: _telefoneController.text.trim(),
      );

      debugPrint('📦 SignupScreen: Resposta do registro: $response');
      await ChatService().initFromStoredUser();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Mostrar dialog de verificação de email
        _showEmailVerificationDialog(_emailController.text.trim());
      }
    } on ValidationException catch (e) {
      // Erro de validação da API
      setState(() {
        _errorMessage = _formatValidationErrors(e.errors);
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage ?? 'Erro de validação'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on ApiException catch (e) {
      // Erro da API
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      // Erro desconhecido
      setState(() {
        _errorMessage = 'Erro inesperado. Tente novamente.';
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro ao criar conta. Tente novamente.'),
            backgroundColor: Colors.red,
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 239, 243),
      body: SafeArea(
        child: SingleChildScrollView(
          child: SizedBox(
            height: size.height,
            child: Stack(
              children: [
                // Logo no topo
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Image.asset(
                      Localfiles.logo2,
                      width: 200,
                      height: 200,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.person_add,
                          size: 80,
                          color: Color(0xFF1A237E),
                        );
                      },
                    ),
                  ),
                ),

                // Widget branco centralizado
                Positioned(
                  top: 160,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: size.width * 0.80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.grey[400]!,
                          width: 1.5,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Registar Encarregado',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: const Color.fromARGB(255, 31, 42, 68),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Mensagem de erro geral
                            if (_errorMessage != null)
                              Container(
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.red.shade200,
                                  ),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: GoogleFonts.poppins(
                                    color: Colors.red.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),

                            // Campo Nome Completo
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Nome Completo',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF333333),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _isNomeFocused
                                          ? const Color(0xFFCE93D8)
                                          : (_nomeError != null
                                                ? Colors.red
                                                : Colors.grey[300]!),
                                      width: _isNomeFocused ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Icon(
                                          Icons.person_outline,
                                          size: 18,
                                          color: _isNomeFocused
                                              ? const Color(0xFFCE93D8)
                                              : Colors.grey[500],
                                        ),
                                      ),
                                      Expanded(
                                        child: TextField(
                                          focusNode: _nomeFocusNode,
                                          controller: _nomeController,
                                          enabled: !_isLoading,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText:
                                                'Digite seu nome completo',
                                            hintStyle: TextStyle(
                                              color: Color(0xFFBDBDBD),
                                              fontSize: 12,
                                            ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                  vertical: 12,
                                                ),
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_nomeError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      left: 8,
                                    ),
                                    child: Text(
                                      _nomeError!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // Campo Email
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Email',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF333333),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _isEmailFocused
                                          ? const Color(0xFFCE93D8)
                                          : (_emailError != null
                                                ? Colors.red
                                                : Colors.grey[300]!),
                                      width: _isEmailFocused ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Icon(
                                          Icons.email_outlined,
                                          size: 18,
                                          color: _isEmailFocused
                                              ? const Color(0xFFCE93D8)
                                              : Colors.grey[500],
                                        ),
                                      ),
                                      Expanded(
                                        child: TextField(
                                          focusNode: _emailFocusNode,
                                          controller: _emailController,
                                          enabled: !_isLoading,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText: 'seu@email.com',
                                            hintStyle: TextStyle(
                                              color: Color(0xFFBDBDBD),
                                              fontSize: 12,
                                            ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                  vertical: 12,
                                                ),
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_emailError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      left: 8,
                                    ),
                                    child: Text(
                                      _emailError!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // Campo Telefone
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Telefone',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF333333),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _isTelefoneFocused
                                          ? const Color(0xFFCE93D8)
                                          : (_telefoneError != null
                                                ? Colors.red
                                                : Colors.grey[300]!),
                                      width: _isTelefoneFocused ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Icon(
                                          Icons.phone_outlined,
                                          size: 18,
                                          color: _isTelefoneFocused
                                              ? const Color(0xFFCE93D8)
                                              : Colors.grey[500],
                                        ),
                                      ),
                                      Expanded(
                                        child: TextField(
                                          focusNode: _telefoneFocusNode,
                                          controller: _telefoneController,
                                          enabled: !_isLoading,
                                          keyboardType: TextInputType.phone,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText: '84 123 4567',
                                            hintStyle: TextStyle(
                                              color: Color(0xFFBDBDBD),
                                              fontSize: 12,
                                            ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                  vertical: 12,
                                                ),
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_telefoneError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      left: 8,
                                    ),
                                    child: Text(
                                      _telefoneError!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // Campo Senha
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Senha',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF333333),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _isSenhaFocused
                                          ? const Color(0xFFCE93D8)
                                          : (_senhaError != null
                                                ? Colors.red
                                                : Colors.grey[300]!),
                                      width: _isSenhaFocused ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Icon(
                                          Icons.lock_outline,
                                          size: 18,
                                          color: _isSenhaFocused
                                              ? const Color(0xFFCE93D8)
                                              : Colors.grey[500],
                                        ),
                                      ),
                                      Expanded(
                                        child: TextField(
                                          focusNode: _senhaFocusNode,
                                          controller: _senhaController,
                                          enabled: !_isLoading,
                                          obscureText: _obscurePassword,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: '••••••••',
                                            hintStyle: const TextStyle(
                                              color: Color(0xFFBDBDBD),
                                              fontSize: 12,
                                            ),
                                            border: InputBorder.none,
                                            suffixIcon: IconButton(
                                              icon: _obscurePassword
                                                  ? Image.asset(
                                                      Localfiles.eye,
                                                      width: 18,
                                                      height: 18,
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
                                                              size: 18,
                                                            );
                                                          },
                                                    )
                                                  : Icon(
                                                      Icons.visibility,
                                                      color: Colors.grey[500],
                                                      size: 18,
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
                                                  vertical: 12,
                                                ),
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_senhaError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      left: 8,
                                    ),
                                    child: Text(
                                      _senhaError!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // Checkbox dos Termos
                            GestureDetector(
                              onTap: _isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _aceitaTermos = !_aceitaTermos;
                                        if (_aceitaTermos) {
                                          _termosError = null;
                                        }
                                      });
                                    },
                              child: Container(
                                width: double.infinity,
                                child: Stack(
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Checkbox(
                                            value: _aceitaTermos,
                                            onChanged: _isLoading
                                                ? null
                                                : (bool? value) {
                                                    setState(() {
                                                      _aceitaTermos =
                                                          value ?? false;
                                                      if (_aceitaTermos) {
                                                        _termosError = null;
                                                      }
                                                    });
                                                  },
                                            activeColor: const Color(
                                              0xFF1A237E,
                                            ),
                                            checkColor: Colors.white,
                                          ),
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets.only(
                                                top: 12,
                                              ),
                                              child: Text(
                                                'Confirmo que li e aceito os termos',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 11,
                                                  color: const Color(
                                                    0xFF333333,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: DashedBorderPainter(
                                          color: _termosError != null
                                              ? Colors.red
                                              : const Color(0xFFCE93D8),
                                          strokeWidth: 1.5,
                                          dashPattern: const [6, 4],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_termosError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4, left: 8),
                                child: Text(
                                  _termosError!,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 10,
                                  ),
                                ),
                              ),

                            const SizedBox(height: 20),

                            // Botão Registrar
                            Center(
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _registrar,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color.fromARGB(
                                      255,
                                      31,
                                      42,
                                      68,
                                    ),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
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
                                          children: [
                                            Text(
                                              'Registrar',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.arrow_forward,
                                              size: 16,
                                              weight: 800,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Texto "Já tem conta?" - vai para LoginScreen
                Positioned(
                  top: 600,
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                            },
                      child: Text(
                        'Já tem conta? Entrar',
                        style: GoogleFonts.poppins(
                          color: _isLoading
                              ? Colors.grey[400]
                              : Colors.grey[600],
                          fontSize: 15,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Custom painter para desenhar borda tracejada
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
