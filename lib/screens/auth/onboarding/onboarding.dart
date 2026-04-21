import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/screens/auth/onboarding/init.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentPage = 0;
  final PageController _pageController = PageController();

  final List<OnboardingData> _pages = [
    OnboardingData(
      image: Localfiles.onboadimg1,
      title: 'A Triagem Não É Um Teste.',
      description:
          'A triagem ajuda-nos a perceber como está a crescer e aprender o seu filho - desde aspectos emocionais e motores até à leitura e matemática',
    ),
    OnboardingData(
      image: Localfiles.onboarding2,
      title: 'Detectar cedo.Agir rápido.',
      description:
          'Quanto mais cedo soubermos das dificuldades da criança, mais eficaz será o apoio',
    ),
    OnboardingData(
      image: Localfiles.onboarding3,
      title: 'Uma jornada simples e intuitiva',
      description:
          'Oito passos, 5-7 minutos.Feedback constante e suporte ao longo do processo',
    ),
  ];

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const InitialScreen()),
      );
    }
  }

  void _skip() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const InitialScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 60, left: 20, right: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(
                      _pages.length,
                      (index) => Container(
                        margin: const EdgeInsets.only(right: 10),
                        width: 35,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? const Color(0xFF1A237E)
                              : Colors.grey[400],
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _skip,
                    child: Text(
                      'Pular',
                      style: GoogleFonts.poppins(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment:
                          CrossAxisAlignment.start, // Alinhamento start
                      children: [
                        // Imagem centralizada
                        Center(
                          child: Image.asset(
                            _pages[index].image,
                            width: 270,
                            height: 270,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 50),
                        // Título alinhado à esquerda
                        Text(
                          _pages[index].title,
                          style: GoogleFonts.poppins(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                          textAlign: TextAlign.start, // Alinhado à esquerda
                        ),
                        const SizedBox(height: 20),
                        // Descrição alinhada à esquerda
                        Text(
                          _pages[index].description,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: const Color(0xFF1A237E),
                            height: 1.5,
                          ),
                          textAlign: TextAlign.start, // Alinhado à esquerda
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Center(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.7,
                  child: ElevatedButton(
                    onPressed: _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 31, 42, 68),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 2,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentPage == _pages.length - 1
                              ? 'Começar'
                              : 'Próximo',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _currentPage == _pages.length - 1
                              ? Icons.check_circle
                              : Icons.arrow_forward,
                          size: 30,
                          weight: 800,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class OnboardingData {
  final String image;
  final String title;
  final String description;

  OnboardingData({
    required this.image,
    required this.title,
    required this.description,
  });
}
