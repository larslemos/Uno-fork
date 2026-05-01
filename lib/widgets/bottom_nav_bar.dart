import 'package:flutter/material.dart';
import 'package:uno/core/api/auth_manager.dart';
import 'package:uno/screens/home/home_page.dart';
import 'package:uno/screens/home/mensagens_screen.dart';
import 'package:uno/screens/home/perfil_screen.dart';
import 'package:uno/screens/home/relatorios_screen.dart';
import 'package:uno/screens/auth/login_screen.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({super.key});

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  int _selectedIndex = 0;
  late AuthManager _authManager;

  final List<Widget> _screens = [
    const HomeScreen(),
    const RelatoriosScreen(),
    const MensagensScreen(),
    const PerfilScreen(),
  ];

  final List<BottomNavItem> _navItems = [
    BottomNavItem(icon: Localfiles.init, label: 'Início'),
    BottomNavItem(icon: Localfiles.rel, label: 'Relatórios'),
    BottomNavItem(icon: Localfiles.msg, label: 'Mensagens'),
    BottomNavItem(icon: Localfiles.profile, label: 'Perfil'),
  ];

  @override
  void initState() {
    super.initState();
    _authManager = AuthManager();

    // Registrar callback para quando o token expira
    _authManager.setOnTokenExpired(_handleTokenExpired);
  }

  @override
  void dispose() {
    super.dispose();
  }

  // Tratar token expirado
  void _handleTokenExpired() {
    if (mounted) {
      // Mostrar mensagem de alerta
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Sessão Expirada'),
          content: const Text('Sua sessão expirou. Faça login novamente.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Fechar dialog
                // Redirecionar para login
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (Route<dynamic> route) => false,
                );
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        height: 70, // Altura perfeita: nem muito alta, nem baixa demais
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 231, 220, 241),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: _navItems.asMap().entries.map((entry) {
            int index = entry.key;
            BottomNavItem item = entry.value;
            bool isSelected = _selectedIndex == index;

            return GestureDetector(
              onTap: () => setState(() => _selectedIndex = index),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize:
                    MainAxisSize.min, // Garante centralização vertical
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color.fromARGB(255, 199, 181, 223)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Image.asset(
                      item.icon,
                      width: 20,
                      height: 20,
                      color: isSelected
                          ? const Color(0xFF6B3FA0)
                          : const Color(0xFF9B8AAA),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: isSelected
                          ? const Color(0xFF6B3FA0)
                          : const Color(0xFF9B8AAA),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class BottomNavItem {
  final String icon;
  final String label;
  BottomNavItem({required this.icon, required this.label});
}
