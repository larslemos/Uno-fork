import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uno/core/api/auth_manager.dart';
import 'package:uno/initial/iniciar.dart';
import 'package:uno/initial/splash_screen.dart';
import 'package:uno/initial/startup_preferences.dart';
import 'package:uno/screens/auth/onboarding/init.dart';
import 'package:uno/screens/auth/onboarding/onboarding.dart';
import 'package:uno/screens/auth/login_screen.dart';
import 'package:uno/screens/auth/signup_screen.dart';
import 'package:uno/screens/home/reset_password.dart';
import 'package:uno/services/deep_link_service.dart';
import 'package:uno/services/chat_service.dart'; // ⭐ ADICIONAR
import 'package:uno/services/message_notification_service.dart';
import 'package:uno/widgets/bottom_nav_bar.dart';
import 'package:uno/debug_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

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
      home: const AppStartupScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const BottomNavBar(),
        '/signup': (context) => const SignupScreen(),
        '/iniciar': (context) => const Iniciar(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/initial': (context) => const InitialScreen(),
        '/reset-password': (context) => const ResetPasswordScreen(),
        '/debug': (context) => const DebugScreen(),
      },
    );
  }
}

class AppStartupScreen extends StatefulWidget {
  const AppStartupScreen({super.key});

  @override
  State<AppStartupScreen> createState() => _AppStartupScreenState();
}

class _AppStartupScreenState extends State<AppStartupScreen> {
  @override
  void initState() {
    super.initState();
    _startApp();
  }

  Future<void> _startApp() async {
    await Future.delayed(const Duration(seconds: 2));

    final prefs = await SharedPreferences.getInstance();
    final initialFlowCompleted =
        prefs.getBool(StartupPreferences.initialFlowCompletedKey) ?? false;

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            initialFlowCompleted ? const AuthChecker() : const Iniciar(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}

class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

// auth_checker.dart - VERSÃO CORRIGIDA
class _AuthCheckerState extends State<AuthChecker> {
  final AuthManager _authManager = AuthManager();
  final ChatService _chatService = ChatService();
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      final isAuth = await _authManager.isAuthenticated();
      debugPrint('🔍 AuthChecker: Autenticado? $isAuth');

      if (isAuth) {
        final userData = await _authManager.getUserData();

        if (userData != null) {
          debugPrint('✅ AuthChecker: Token válido');
          debugPrint('📦 Estrutura userData: ${userData.keys}');

          // Buscar backend_user_id de múltiplos lugares
          String? backendUserId;

          if (userData.containsKey('user') && userData['user'] != null) {
            backendUserId = userData['user']['id']?.toString();
            debugPrint('🔍 Tentativa 1 (user.id): $backendUserId');
          }

          if ((backendUserId == null || backendUserId.isEmpty) &&
              userData.containsKey('person') &&
              userData['person'] != null) {
            backendUserId = userData['person']['id']?.toString();
            debugPrint('🔍 Tentativa 2 (person.id): $backendUserId');
          }

          if (backendUserId == null || backendUserId.isEmpty) {
            backendUserId = userData['id']?.toString();
            debugPrint('🔍 Tentativa 3 (id): $backendUserId');
          }

          if (backendUserId != null && backendUserId.isNotEmpty) {
            debugPrint('✅ Backend User ID encontrado: $backendUserId');

            // Mostrar loading enquanto inicializa o chat
            setState(() => _isLoading = true);

            // Inicializar ChatService com timeout
            final initFuture = _chatService
                .init(backendUserId)
                .timeout(
                  const Duration(seconds: 15),
                  onTimeout: () {
                    debugPrint('⚠️ Timeout na inicialização do ChatService');
                    return false;
                  },
                );

            final initialized = await initFuture;

            if (initialized) {
              debugPrint('✅ ChatService inicializado com sucesso');
              await MessageNotificationService().startListening();
              _isAuthenticated = true;
            } else {
              debugPrint('⚠️ ChatService falhou, mas continuando com auth');
              // Mesmo se o chat falhar, o usuário está autenticado
              _isAuthenticated = true;

              // Mostrar aviso mas continuar
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Chat disponível em breve'),
                    backgroundColor: Colors.orange,
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            }
          } else {
            debugPrint('⚠️ backendUserId não encontrado');
            _isAuthenticated = true; // Autenticado mas sem chat
          }
        } else {
          debugPrint('⚠️ userData é null');
          await _authManager.clearInvalidToken();
          _isAuthenticated = false;
        }
      } else {
        _isAuthenticated = false;
      }
    } catch (e) {
      debugPrint('❌ AuthChecker: Erro: $e');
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
      return Scaffold(
        backgroundColor: const Color(0xFF1F294E),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/logo2.png', width: 120, height: 120),
              const SizedBox(height: 20),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              const SizedBox(height: 20),
              Text(
                'Inicializando...',
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    if (_isAuthenticated) {
      return const BottomNavBar();
    } else {
      return const LoginScreen();
    }
  }
}
