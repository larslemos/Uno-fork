import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/widgets/utilis/localfiles.dart';

class InitialScreen extends StatefulWidget {
  const InitialScreen({super.key});

  @override
  State<InitialScreen> createState() => _InitialScreenState();
}

class _InitialScreenState extends State<InitialScreen> {
  final List<SectionData> _sections = [
    SectionData(icon: Localfiles.his, name: 'Histórico Escolar'),
    SectionData(icon: Localfiles.eye2, name: 'Visão'),
    SectionData(icon: Localfiles.ear, name: 'Audição'),
    SectionData(icon: Localfiles.com, name: 'Comunicação e Linguagem'),
    SectionData(
      icon: Localfiles.av,
      name: 'Avaliação Cognitiva e\nFuncional',
    ), // Quebra de linha adicionada
    SectionData(icon: Localfiles.mob, name: 'Mobilidade e Motricidade'),
    SectionData(icon: Localfiles.auto, name: 'Autonomia Funcional'),
    SectionData(icon: Localfiles.sm, name: 'Saúde Mental'),
  ];

  List<bool> _selectedSections = List.generate(8, (index) => false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            children: [
              // Título alinhado no start
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Conheça os 8 domínios funcionais',
                  style: GoogleFonts.poppins(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F294E),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Grid fixo sem scroll
              Expanded(
                child: GridView.count(
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  childAspectRatio: 1.35,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 15,
                  children: List.generate(_sections.length, (index) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedSections[index] = !_selectedSections[index];
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey[400]!,
                            width: 1.2,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Ícone
                              Container(
                                width: 28,
                                height: 30,
                                child: Image.asset(
                                  _sections[index].icon,
                                  width: 25,
                                  height: 25,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Icon(
                                      Icons.folder_outlined,
                                      size: 22,
                                      color: Colors.grey[600],
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Nome da seção
                              Text(
                                _sections[index].name,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1F294E),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              // Indicador de seleção
                              if (_selectedSections[index])
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F294E),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    size: 8,
                                    color: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              // Botão Finalizar fixo no final
              Center(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.7,
                  child: ElevatedButton(
                    onPressed: () {
                      List<String> selected = [];
                      for (int i = 0; i < _selectedSections.length; i++) {
                        if (_selectedSections[i]) {
                          selected.add(_sections[i].name);
                        }
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            selected.isEmpty
                                ? 'Nenhuma seção selecionada'
                                : 'Selecionado: ${selected.join(", ")}',
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F294E),
                      foregroundColor: const Color(0xFFF5F0E8),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      'Finalizar',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionData {
  final String icon;
  final String name;

  SectionData({required this.icon, required this.name});
}
