import 'package:flutter/material.dart';
import 'package:uno/screens/auth/onboarding/init.dart';
import 'package:uno/screens/auth/onboarding/onboarding.dart';
import 'package:uno/screens/auth/signup_screen.dart';
import 'package:uno/screens/home/home_page.dart';
import 'package:uno/screens/triagem/parabens_screen.dart';
import 'package:uno/screens/triagem/triagem_screen.dart';
import 'package:uno/widgets/bottom_nav_bar.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ParabensScreen(educandoNome: '', educandoId: '', onVoltar: () {}),
    );
  }
}
