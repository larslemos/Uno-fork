import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // ADICIONADO
import 'package:uno/screens/auth/onboarding/init.dart';
import 'package:uno/screens/auth/onboarding/onboarding.dart';
import 'package:uno/screens/auth/signup_screen.dart';
import 'package:uno/screens/home/home_page.dart';
import 'package:uno/screens/triagem/parabens_screen.dart';
import 'package:uno/screens/triagem/triagem_screen.dart';
import 'package:uno/widgets/bottom_nav_bar.dart';

void main() async {
  // ADICIONADO 'async'
  WidgetsFlutterBinding.ensureInitialized(); // ADICIONADO
  await dotenv.load(); // ADICIONADO - Carrega o arquivo .env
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
        fontFamily: 'Poppins', // Se tiver a fonte configurada
      ),
      // CONFIGURAÇÕES DE LOCALIZAÇÃO - ESSENCIAIS PARA O DATE PICKER
      locale: const Locale('pt', 'MZ'), // Português de Moçambique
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
      home: const BottomNavBar(),
    );
  }
}
