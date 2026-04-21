import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _isEmailFocused = false;
  bool _isPasswordFocused = false;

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
  }

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),

                        Center(
                          child: Image.asset(
                            Localfiles.logo2,
                            width: 200,
                            height: 200,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.image_not_supported,
                                size: 100,
                                color: Color(0xFF1A237E),
                              );
                            },
                          ),
                        ),

                        Center(
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.80,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: Colors.grey[300]!,
                                width: 1.5,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(28.0),
                              child: Column(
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

                                  const SizedBox(height: 32),

                                  // Campo de Email
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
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
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                      hintText: 'seu@email.com',
                                                      hintStyle: TextStyle(
                                                        color: Color(
                                                          0xFFBDBDBD,
                                                        ),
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
                                                    color: const Color(
                                                      0xFFCE93D8,
                                                    ),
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

                                  // Campo de Senha com Localfiles.eye
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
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
                                                            color: Colors
                                                                .grey[500],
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
                                                        : Icon(
                                                            Icons.visibility,
                                                            color: Colors
                                                                .grey[500],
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
                                                    color: const Color(
                                                      0xFFCE93D8,
                                                    ),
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

                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: GestureDetector(
                                      onTap: () {},
                                      child: Text(
                                        'Esqueceu a senha?',
                                        style: GoogleFonts.poppins(
                                          color: Colors.grey[600],
                                          fontSize: 12,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 32),

                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {},
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF1F294E,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        elevation: 2,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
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
                        ),

                        const SizedBox(height: 30),

                        Center(
                          child: GestureDetector(
                            onTap: () {},
                            child: Text(
                              'Ainda não tem conta? Criar',
                              style: GoogleFonts.poppins(
                                color: Colors.grey[600],
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        Center(
                          child: GestureDetector(
                            onTap: () {},
                            child: Text(
                              'Precisa de ajuda?',
                              style: GoogleFonts.poppins(
                                color: Colors.grey[600],
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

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
