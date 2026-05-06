import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/auth_manager.dart';
import 'package:uno/screens/auth/login_screen.dart';
import 'package:uno/screens/auth/signup_screen.dart';
import 'package:uno/services/deep_link_service.dart';
import 'package:uno/widgets/bottom_nav_bar.dart';
import 'package:uno/debug_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();
  final deepLinkService = DeepLinkService();
  await deepLinkService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Uno App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: GoogleFonts.poppins().fontFamily,
      ),
      locale: const Locale('pt', 'MZ'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('pt', 'MZ'),
        Locale('pt', 'BR'),
        Locale('en', 'US'),
      ],
      home: const AuthChecker(), // Tela que decide qual rota seguir
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const BottomNavBar(),
        '/signup': (context) => const SignupScreen(),
        '/debug': (context) => const DebugScreen(),
      },
    );
  }
}

// Widget que decide qual tela mostrar baseado na autenticação
class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  final AuthManager _authManager = AuthManager();
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      // Verificar se está autenticado
      final isAuth = await _authManager.isAuthenticated();
      debugPrint('🔍 AuthChecker: Autenticado? $isAuth');

      if (isAuth) {
        // Verificar se o token ainda é válido tentando buscar dados do usuário
        try {
          final userData = await _authManager.getUserData();
          if (userData != null) {
            debugPrint('✅ AuthChecker: Token válido');
            _isAuthenticated = true;
          } else {
            debugPrint('⚠️ AuthChecker: Token inválido, limpando...');
            await _authManager.clearInvalidToken();
            _isAuthenticated = false;
          }
        } catch (e) {
          debugPrint('❌ AuthChecker: Erro ao validar token: $e');
          await _authManager.clearInvalidToken();
          _isAuthenticated = false;
        }
      } else {
        _isAuthenticated = false;
      }
    } catch (e) {
      debugPrint('❌ AuthChecker: Erro na verificação: $e');
      _isAuthenticated = false;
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
    if (_isLoading) {
      // Tela de carregamento rápido (não é splash, só um indicador)
      return Scaffold(
        backgroundColor: const Color(0xFF1F294E),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/logo2.png',
                width: 120,
                height: 120,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.school,
                    size: 60,
                    color: Colors.white,
                  );
                },
              ),
              const SizedBox(height: 20),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ],
          ),
        ),
      );
    }

    // Redirecionar para a tela correta
    if (_isAuthenticated) {
      return const BottomNavBar();
    } else {
      return const LoginScreen();
    }
  }
}
