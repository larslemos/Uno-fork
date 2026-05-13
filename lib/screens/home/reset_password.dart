// lib/screens/auth/reset_password_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String? initialEmail;
  final String? userId;
  final String? hash;
  final String? signature;
  final String? expires;

  const ResetPasswordScreen({
    super.key,
    this.initialEmail,
    this.userId,
    this.hash,
    this.signature,
    this.expires,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  bool _isSuccess = false;

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  bool _isEmailFocused = false;
  bool _isPasswordFocused = false;
  bool _isConfirmPasswordFocused = false;

  // Password strength indicators
  bool _hasMinLength = false;
  bool _hasUppercase = false;
  bool _hasLowercase = false;
  bool _hasNumber = false;
  bool _hasSpecialChar = false;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail ?? '';
    _passwordController.addListener(_checkPasswordStrength);
    _confirmPasswordController.addListener(_refreshPasswordMatch);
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
    _confirmPasswordFocusNode.addListener(() {
      setState(() {
        _isConfirmPasswordFocused = _confirmPasswordFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _passwordController.removeListener(_checkPasswordStrength);
    _confirmPasswordController.removeListener(_refreshPasswordMatch);
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    _apiService.dispose();
    super.dispose();
  }

  bool get _hasResetParams {
    return widget.userId != null &&
        widget.hash != null &&
        widget.signature != null &&
        widget.expires != null;
  }

  void _refreshPasswordMatch() {
    if (mounted) setState(() {});
  }

  void _checkPasswordStrength() {
    final password = _passwordController.text;
    setState(() {
      _hasMinLength = password.length >= 8;
      _hasUppercase = password.contains(RegExp(r'[A-Z]'));
      _hasLowercase = password.contains(RegExp(r'[a-z]'));
      _hasNumber = password.contains(RegExp(r'[0-9]'));
      _hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    });
  }

  bool _isPasswordStrong() {
    return _hasMinLength &&
        _hasUppercase &&
        _hasLowercase &&
        _hasNumber &&
        _hasSpecialChar;
  }

  bool _validateFields() {
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, insira uma nova senha';
      });
      return false;
    }

    if (password.length < 8) {
      setState(() {
        _errorMessage = 'A senha deve ter no mínimo 8 caracteres';
      });
      return false;
    }

    if (!_isPasswordStrong()) {
      setState(() {
        _errorMessage = 'A senha não atende aos requisitos de segurança';
      });
      return false;
    }

    if (confirmPassword.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, confirme a nova senha';
      });
      return false;
    }

    if (password != confirmPassword) {
      setState(() {
        _errorMessage = 'As senhas não coincidem';
      });
      return false;
    }

    return true;
  }

  bool _validateEmail() {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, insira o seu email';
      });
      return false;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() {
        _errorMessage = 'Por favor, insira um email válido';
      });
      return false;
    }

    return true;
  }

  String _formatValidationErrors(Map<String, dynamic> errors) {
    final messages = <String>[];
    errors.forEach((field, fieldErrors) {
      if (fieldErrors is List) {
        messages.addAll(fieldErrors.map((error) => error.toString()));
      } else {
        messages.add(fieldErrors.toString());
      }
    });
    return messages.join('\n');
  }

  Future<void> _handleSendResetLink() async {
    if (!_validateEmail()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await _apiService.forgotPassword(email: _emailController.text.trim());

      if (!mounted) return;
      setState(() {
        _isSuccess = true;
        _isLoading = false;
        _successMessage =
            'Enviamos um link de recuperação para ${_emailController.text.trim()}. Abra o link no email para criar uma nova palavra-passe.';
      });
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _formatValidationErrors(e.errors);
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ ResetPasswordScreen: Erro ao enviar link - $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Erro ao enviar link de recuperação. Tente novamente.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleResetPassword() async {
    if (!_validateFields()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    if (!_hasResetParams) {
      setState(() {
        _errorMessage =
            'Link de redefinição inválido. Solicite um novo link por email.';
        _isLoading = false;
      });
      return;
    }

    try {
      await _apiService.resetPassword(
        id: widget.userId!,
        hash: widget.hash!,
        signature: widget.signature!,
        expires: widget.expires!,
        password: _passwordController.text,
      );

      if (!mounted) return;
      setState(() {
        _isSuccess = true;
        _isLoading = false;
        _successMessage =
            'Agora pode fazer login com a sua nova palavra-passe.';
      });
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _formatValidationErrors(e.errors);
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ ResetPasswordScreen: Erro ao redefinir senha - $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Erro ao redefinir palavra-passe. Tente novamente.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isSuccess
              ? (_hasResetParams ? 'Senha Redefinida' : 'Email Enviado')
              : (_hasResetParams ? 'Redefinir Senha' : 'Recuperar Senha'),
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
      ),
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

                      // Ícone/Ilustração
                      const SizedBox(height: 24),

                      Image.asset(
                        Localfiles.fam,
                        width: 200,
                        height: 200,
                        fit: BoxFit.contain,
                      ),

                      // Título e descrição
                      Text(
                        _isSuccess
                            ? (_hasResetParams
                                  ? 'Palavra-passe redefinida!'
                                  : 'Verifique o seu email')
                            : (_hasResetParams
                                  ? 'Criar nova palavra-passe'
                                  : 'Recuperar palavra-passe'),
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1F294E),
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 12),

                      if (!_isSuccess)
                        Text(
                          _hasResetParams
                              ? 'A sua nova palavra-passe deve ser diferente das anteriores'
                              : 'Digite o seu email para receber o link de recuperação',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),

                      const SizedBox(height: 32),

                      if (_isSuccess)
                        _buildSuccessWidget(context)
                      else
                        _hasResetParams
                            ? _buildResetPasswordForm()
                            : _buildRequestResetForm(),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRequestResetForm() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.90,
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[300]!, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _errorMessage!,
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade700,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            _buildEmailField(),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSendResetLink,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F294E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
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
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Enviar Link',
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
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Email',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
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
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isLoading,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'seu@email.com',
                    hintStyle: TextStyle(
                      color: Color(0xFFBDBDBD),
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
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
                    painter: DashedBorderPainterReset(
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
    );
  }

  Widget _buildResetPasswordForm() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.90,
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[300]!, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mensagem de erro
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _errorMessage!,
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade700,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),

            // Campo de Nova Senha
            _buildPasswordField(),

            const SizedBox(height: 20),

            // Indicadores de força da senha
            if (_passwordController.text.isNotEmpty)
              _buildPasswordStrengthIndicator(),

            const SizedBox(height: 20),

            // Campo de Confirmar Senha
            _buildConfirmPasswordField(),

            const SizedBox(height: 32),

            // Botão Redefinir
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleResetPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F294E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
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
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Redefinir Senha',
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
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Nova Palavra-passe',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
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
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Digite a nova palavra-passe',
                    hintStyle: const TextStyle(
                      color: Color(0xFFBDBDBD),
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.grey[500],
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    contentPadding: const EdgeInsets.symmetric(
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
                    painter: DashedBorderPainterReset(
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
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    int strengthCount = 0;
    if (_hasMinLength) strengthCount++;
    if (_hasUppercase) strengthCount++;
    if (_hasLowercase) strengthCount++;
    if (_hasNumber) strengthCount++;
    if (_hasSpecialChar) strengthCount++;

    double strengthProgress = strengthCount / 5;
    Color strengthColor = Colors.red;
    String strengthText = 'Fraca';

    if (strengthProgress >= 0.8) {
      strengthColor = Colors.green;
      strengthText = 'Forte';
    } else if (strengthProgress >= 0.6) {
      strengthColor = Colors.orange;
      strengthText = 'Média';
    } else if (strengthProgress >= 0.4) {
      strengthColor = Colors.deepOrange;
      strengthText = 'Fraca';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Força da palavra-passe',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              Text(
                strengthText,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: strengthColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: strengthProgress,
            backgroundColor: Colors.grey[200],
            color: strengthColor,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildRequirementChip('Mínimo 8 caracteres', _hasMinLength),
              _buildRequirementChip('Letra maiúscula', _hasUppercase),
              _buildRequirementChip('Letra minúscula', _hasLowercase),
              _buildRequirementChip('Número', _hasNumber),
              _buildRequirementChip('Caractere especial', _hasSpecialChar),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementChip(String text, bool isMet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isMet ? const Color(0x1A4CAF50) : const Color(0x1A9E9E9E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMet ? Colors.green : Colors.grey,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.circle_outlined,
            size: 12,
            color: isMet ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: isMet ? Colors.green[700] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Confirmar Palavra-passe',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isConfirmPasswordFocused
                        ? Colors.transparent
                        : Colors.grey[300]!,
                    width: 1,
                  ),
                ),
                child: TextField(
                  focusNode: _confirmPasswordFocusNode,
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  enabled: !_isLoading,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Confirme a nova palavra-passe',
                    hintStyle: const TextStyle(
                      color: Color(0xFFBDBDBD),
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.grey[500],
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    isDense: true,
                  ),
                ),
              ),
              if (_isConfirmPasswordFocused)
                Positioned.fill(
                  child: CustomPaint(
                    painter: DashedBorderPainterReset(
                      color: const Color(0xFFCE93D8),
                      strokeWidth: 2,
                      dashPattern: const [6, 4],
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Mostrar indicação se as senhas coincidem
        if (_confirmPasswordController.text.isNotEmpty &&
            _passwordController.text.isNotEmpty &&
            _passwordController.text != _confirmPasswordController.text)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              'As palavras-passe não coincidem',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.orange[700],
              ),
            ),
          ),
        if (_confirmPasswordController.text.isNotEmpty &&
            _passwordController.text.isNotEmpty &&
            _passwordController.text == _confirmPasswordController.text)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Row(
              children: [
                Icon(Icons.check_circle, size: 12, color: Colors.green[600]),
                const SizedBox(width: 4),
                Text(
                  'As palavras-passe coincidem',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.green[600],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSuccessWidget(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.90,
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[300]!, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 24),
            Text(
              _hasResetParams
                  ? 'Palavra-passe redefinida com sucesso!'
                  : 'Link de recuperação enviado!',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F294E),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _successMessage ??
                  (_hasResetParams
                      ? 'Agora pode fazer login com a sua nova palavra-passe'
                      : 'Abra o link recebido por email para criar uma nova palavra-passe.'),
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Navegar para a tela de login
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F294E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  'Ir para o Login',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Painter para borda tracejada
class DashedBorderPainterReset extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;

  const DashedBorderPainterReset({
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
