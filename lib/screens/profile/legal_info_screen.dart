import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LegalInfoScreen extends StatelessWidget {
  final String title;
  final List<LegalSection> sections;

  const LegalInfoScreen({
    super.key,
    required this.title,
    required this.sections,
  });

  const LegalInfoScreen.terms({super.key})
    : title = 'Termos e condições',
      sections = _termsSections;

  const LegalInfoScreen.privacy({super.key})
    : title = 'Políticas de privacidade',
      sections = _privacySections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 247, 239),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 251, 247, 239),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F294E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F294E),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1F294E),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Última atualização: 2026',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[300]!, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < sections.length; i++) ...[
                      _LegalSectionView(section: sections[i]),
                      if (i != sections.length - 1) const SizedBox(height: 18),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LegalSection {
  final String title;
  final String body;

  const LegalSection({required this.title, required this.body});
}

class _LegalSectionView extends StatelessWidget {
  final LegalSection section;

  const _LegalSectionView({required this.section});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F294E),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          section.body,
          style: GoogleFonts.poppins(
            fontSize: 13,
            height: 1.55,
            color: const Color(0xFF333333),
          ),
        ),
      ],
    );
  }
}

const List<LegalSection> _termsSections = [
  LegalSection(
    title: '1. Aceitação dos termos',
    body:
        'Ao utilizar a app Plasir, o utilizador confirma que leu e aceita estes termos. Caso não concorde, deve interromper o uso da aplicação.',
  ),
  LegalSection(
    title: '2. Finalidade da app',
    body:
        'A app apoia encarregados e instituições no acompanhamento de educandos, triagens, relatórios e comunicação. As informações apresentadas servem como apoio e não substituem avaliação clínica, pedagógica ou institucional especializada.',
  ),
  LegalSection(
    title: '3. Responsabilidade do utilizador',
    body:
        'O utilizador deve fornecer dados verdadeiros, manter as suas credenciais seguras e usar a app de forma respeitosa. Não é permitido usar a plataforma para abuso, fraude, assédio ou partilha indevida de dados de terceiros.',
  ),
  LegalSection(
    title: '4. Dados de educandos',
    body:
        'Ao registar dados de um educando, o utilizador declara ter legitimidade para o fazer. Os dados devem ser usados apenas para acompanhamento educacional e suporte ao desenvolvimento do educando.',
  ),
  LegalSection(
    title: '5. Mensagens e comunicação',
    body:
        'As mensagens devem ser usadas para comunicação relacionada com acompanhamento, escola, família e apoio ao educando. Conteúdos ofensivos, ilegais ou inadequados podem levar à limitação de acesso.',
  ),
  LegalSection(
    title: '6. Alterações',
    body:
        'A Dondzalandia pode atualizar estes termos para melhorar a app, cumprir requisitos legais ou ajustar funcionalidades. O uso continuado após alterações significa aceitação dos termos atualizados.',
  ),
  LegalSection(
    title: '7. Contacto',
    body:
        'Para dúvidas, suporte ou pedidos relacionados com estes termos, contacte: Contacto@dondzalandia.co.mz.',
  ),
];

const List<LegalSection> _privacySections = [
  LegalSection(
    title: '1. Dados recolhidos',
    body:
        'A app pode recolher dados de conta, contacto, perfil, educandos, triagens, relatórios, mensagens e informações técnicas necessárias para funcionamento e segurança.',
  ),
  LegalSection(
    title: '2. Uso dos dados',
    body:
        'Os dados são usados para autenticação, gestão de educandos, envio e consulta de triagens, criação de relatórios, comunicação entre utilizadores e melhoria da experiência na app.',
  ),
  LegalSection(
    title: '3. Dados sensíveis',
    body:
        'Algumas informações de triagem podem ser sensíveis. A app deve ser usada com cuidado, garantindo que apenas pessoas autorizadas acedem aos dados do educando.',
  ),
  LegalSection(
    title: '4. Mensagens',
    body:
        'As mensagens são armazenadas para permitir histórico de conversas e notificações. O utilizador deve evitar partilhar informações desnecessárias ou conteúdo que viole privacidade de terceiros.',
  ),
  LegalSection(
    title: '5. Partilha de dados',
    body:
        'Os dados não devem ser vendidos. Podem ser partilhados apenas quando necessário para funcionamento da app, cumprimento legal, suporte técnico ou serviços ligados à plataforma.',
  ),
  LegalSection(
    title: '6. Segurança',
    body:
        'São adotadas medidas para proteger dados, mas nenhum sistema é totalmente imune a riscos. O utilizador deve proteger o seu dispositivo, senha e acesso à conta.',
  ),
  LegalSection(
    title: '7. Direitos do utilizador',
    body:
        'O utilizador pode solicitar esclarecimentos, correção ou remoção de dados quando aplicável. Para pedidos de privacidade, contacte: Contacto@dondzalandia.co.mz.',
  ),
];
