import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uno/core/api/api_service.dart';
import 'package:uno/models/educando_data.dart';

class RegisterEducandoScreen extends StatefulWidget {
  const RegisterEducandoScreen({super.key});

  @override
  State<RegisterEducandoScreen> createState() => _RegisterEducandoScreenState();
}

class _RegisterEducandoScreenState extends State<RegisterEducandoScreen> {
  final ApiService _apiService = ApiService();

  // Controllers
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _dataNascimentoController =
      TextEditingController();
  final TextEditingController _numeroDocumentoController =
      TextEditingController();
  final TextEditingController _descricaoDiagnosticoController =
      TextEditingController();

  // Variables
  String? _generoSelecionado;
  String? _tipoDocumentoSelecionado;
  String? _provinciaSelecionada;
  String? _escolaSelecionada;
  String? _classeSelecionada;
  String? _diagnosticoPrevio;
  bool _aceitaTermos = false;
  bool _isLoading = false;

  // Lists from API
  List<Map<String, dynamic>> _escolas = [];
  List<Map<String, dynamic>> _classes = [];
  bool _isLoadingEscolas = true;
  bool _isLoadingClasses = true;
  String? _erroEscolas;
  String? _erroClasses;

  // Error messages
  String? _nomeError;
  String? _dataNascimentoError;
  String? _generoError;
  String? _tipoDocumentoError;
  String? _numeroDocumentoError;
  String? _provinciaError;
  String? _escolaError;
  String? _classeError;
  String? _diagnosticoPrevioError;
  String? _descricaoDiagnosticoError;
  String? _termosError;

  // Focus nodes
  final FocusNode _nomeFocusNode = FocusNode();
  final FocusNode _dataNascimentoFocusNode = FocusNode();
  final FocusNode _numeroDocumentoFocusNode = FocusNode();
  final FocusNode _descricaoDiagnosticoFocusNode = FocusNode();

  // Focus states
  bool _isNomeFocused = false;
  bool _isDataNascimentoFocused = false;
  bool _isNumeroDocumentoFocused = false;
  bool _isDescricaoDiagnosticoFocused = false;

  // Lists for dropdowns
  final List<String> _provinciasMocambique = [
    'Maputo Cidade',
    'Maputo Província',
    'Gaza',
    'Inhambane',
    'Sofala',
    'Manica',
    'Tete',
    'Zambézia',
    'Nampula',
    'Cabo Delgado',
    'Niassa',
  ];

  final List<String> _diagnosticosPrevios = ['Sim', 'Não', 'Não sei informar'];

  final List<Map<String, String>> _tiposDocumento = [
    {'value': 'bilhete', 'label': 'B.I'},
    {'value': 'passaporte', 'label': 'Passaporte'},
    {'value': 'certidao', 'label': 'Certidão de Nascimento'},
  ];

  @override
  void initState() {
    super.initState();
    _carregarDadosIniciais();
    _addFocusListeners();
  }

  Future<void> _carregarDadosIniciais() async {
    setState(() {
      _isLoadingEscolas = true;
      _isLoadingClasses = true;
      _erroEscolas = null;
      _erroClasses = null;
    });

    // Carregar escolas
    try {
      debugPrint('📡 Iniciando carregamento de escolas...');
      final escolasResponse = await _apiService.getSchools();
      debugPrint('📡 Resposta escolas: $escolasResponse');

      final escolas = _extrairListaDaResposta(escolasResponse, [
        'schools',
        'entities',
        'items',
      ]).map(_normalizarOpcao).where(_opcaoValida).toList();

      if (!mounted) return;
      setState(() {
        _escolas = escolas;
        _isLoadingEscolas = false;
        _erroEscolas = escolas.isEmpty ? 'Nenhuma escola encontrada' : null;
      });
      debugPrint('✅ Carregadas ${_escolas.length} escolas');
    } catch (e) {
      debugPrint('❌ Erro ao carregar escolas: $e');
      if (!mounted) return;
      setState(() {
        _isLoadingEscolas = false;
        _erroEscolas = 'Erro ao carregar escolas';
      });
    }

    // Carregar classes
    try {
      debugPrint('📡 Iniciando carregamento de classes...');
      final classesResponse = await _apiService.getGrades();
      debugPrint('📡 Resposta classes: $classesResponse');

      final classes = _extrairListaDaResposta(classesResponse, [
        'grades',
        'classes',
        'items',
      ]).map(_normalizarOpcao).where(_opcaoValida).toList();

      if (!mounted) return;
      setState(() {
        _classes = classes;
        _isLoadingClasses = false;
        _erroClasses = classes.isEmpty ? 'Nenhuma classe encontrada' : null;
      });
      debugPrint('✅ Carregadas ${_classes.length} classes');
    } catch (e) {
      debugPrint('❌ Erro ao carregar classes: $e');
      if (!mounted) return;
      setState(() {
        _isLoadingClasses = false;
        _erroClasses = 'Erro ao carregar classes';
      });
    }
  }

  List<dynamic> _extrairListaDaResposta(
    Map<String, dynamic> response,
    List<String> possibleKeys,
  ) {
    final rootData = response['data'];

    if (rootData is List) return rootData;
    if (rootData is Map<String, dynamic>) {
      final nestedData = rootData['data'];
      if (nestedData is List) return nestedData;

      for (final key in possibleKeys) {
        final value = rootData[key];
        if (value is List) return value;
      }
    }

    for (final key in possibleKeys) {
      final value = response[key];
      if (value is List) return value;
    }

    return [];
  }

  Map<String, dynamic> _normalizarOpcao(dynamic item) {
    if (item is! Map) return {'id': '', 'name': ''};

    final map = Map<String, dynamic>.from(item);
    final entity = map['entity'] is Map
        ? Map<String, dynamic>.from(map['entity'])
        : null;
    final grade = map['grade'] is Map
        ? Map<String, dynamic>.from(map['grade'])
        : null;
    final source = entity ?? grade ?? map;

    final id =
        source['id'] ??
        source['uuid'] ??
        map['id'] ??
        map['entity_id'] ??
        map['grade_id'] ??
        map['value'];
    final name =
        source['name'] ??
        source['full_name'] ??
        source['title'] ??
        source['label'] ??
        map['name'] ??
        map['label'];

    return {'id': id?.toString() ?? '', 'name': name?.toString().trim() ?? ''};
  }

  bool _opcaoValida(Map<String, dynamic> option) {
    return option['id'].toString().isNotEmpty &&
        option['name'].toString().isNotEmpty;
  }

  void _addFocusListeners() {
    _nomeFocusNode.addListener(() {
      if (mounted) setState(() => _isNomeFocused = _nomeFocusNode.hasFocus);
    });
    _dataNascimentoFocusNode.addListener(() {
      if (mounted)
        setState(
          () => _isDataNascimentoFocused = _dataNascimentoFocusNode.hasFocus,
        );
    });
    _numeroDocumentoFocusNode.addListener(() {
      if (mounted)
        setState(
          () => _isNumeroDocumentoFocused = _numeroDocumentoFocusNode.hasFocus,
        );
    });
    _descricaoDiagnosticoFocusNode.addListener(() {
      if (mounted)
        setState(
          () => _isDescricaoDiagnosticoFocused =
              _descricaoDiagnosticoFocusNode.hasFocus,
        );
    });
  }

  @override
  void dispose() {
    _nomeFocusNode.dispose();
    _dataNascimentoFocusNode.dispose();
    _numeroDocumentoFocusNode.dispose();
    _descricaoDiagnosticoFocusNode.dispose();
    super.dispose();
  }

  Future<void> _selecionarDataNascimento() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
      locale: const Locale('pt', 'MZ'),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color.fromARGB(255, 31, 42, 68),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dataNascimentoController.text = _formatarDataExibicao(picked);
        if (_dataNascimentoError != null) _dataNascimentoError = null;
      });
    }
  }

  String _formatarDataExibicao(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _converterDataParaAPI(String data) {
    if (data.isEmpty) return '';
    final partes = data.split('/');
    if (partes.length == 3) {
      return '${partes[2]}-${partes[1].padLeft(2, '0')}-${partes[0].padLeft(2, '0')}';
    }
    return data;
  }

  bool _isDiagnosticoDescricaoRequired() {
    return _diagnosticoPrevio == 'Sim';
  }

  bool _validarCampos() {
    bool isValid = true;

    setState(() {
      if (_nomeController.text.isEmpty) {
        _nomeError = 'Por favor, preencha o nome completo';
        isValid = false;
      } else {
        _nomeError = null;
      }

      if (_dataNascimentoController.text.isEmpty) {
        _dataNascimentoError = 'Por favor, selecione a data de nascimento';
        isValid = false;
      } else {
        _dataNascimentoError = null;
      }

      if (_generoSelecionado == null) {
        _generoError = 'Por favor, selecione o gênero';
        isValid = false;
      } else {
        _generoError = null;
      }

      if (_tipoDocumentoSelecionado == null) {
        _tipoDocumentoError = 'Por favor, selecione o tipo de documento';
        isValid = false;
      } else {
        _tipoDocumentoError = null;
      }

      if (_numeroDocumentoController.text.isEmpty) {
        _numeroDocumentoError = 'Por favor, preencha o número do documento';
        isValid = false;
      } else {
        _numeroDocumentoError = null;
      }

      if (_provinciaSelecionada == null) {
        _provinciaError = 'Por favor, selecione a província';
        isValid = false;
      } else {
        _provinciaError = null;
      }

      if (_escolaSelecionada == null && _escolas.isNotEmpty) {
        _escolaError = 'Por favor, selecione a escola';
        isValid = false;
      } else {
        _escolaError = null;
      }

      if (_classeSelecionada == null && _classes.isNotEmpty) {
        _classeError = 'Por favor, selecione a classe';
        isValid = false;
      } else {
        _classeError = null;
      }

      if (_diagnosticoPrevio == null) {
        _diagnosticoPrevioError = 'Por favor, indique se há diagnóstico prévio';
        isValid = false;
      } else {
        _diagnosticoPrevioError = null;
      }

      if (_isDiagnosticoDescricaoRequired()) {
        if (_descricaoDiagnosticoController.text.isEmpty) {
          _descricaoDiagnosticoError =
              'Por favor, preencha a descrição do diagnóstico prévio';
          isValid = false;
        } else {
          _descricaoDiagnosticoError = null;
        }
      } else {
        _descricaoDiagnosticoError = null;
      }

      if (!_aceitaTermos) {
        _termosError =
            'Você deve aceitar os termos de partilha e uso dos dados';
        isValid = false;
      } else {
        _termosError = null;
      }
    });

    return isValid;
  }

  Future<void> _registrarEducando() async {
    if (!_validarCampos()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final generoAPI = _generoSelecionado == 'Masculino' ? 'Male' : 'Female';

      String? entityId;
      if (_escolaSelecionada != null) {
        final escola = _escolas.firstWhere(
          (e) => e['name'] == _escolaSelecionada,
          orElse: () => {},
        );
        entityId = escola['id'];
        debugPrint('🏫 Escola: $_escolaSelecionada -> ID: $entityId');
      }

      String? gradeId;
      if (_classeSelecionada != null) {
        final classe = _classes.firstWhere(
          (c) => c['name'] == _classeSelecionada,
          orElse: () => {},
        );
        gradeId = classe['id'];
        debugPrint('📚 Classe: $_classeSelecionada -> ID: $gradeId');
      }

      final response = await _apiService.registerChild(
        fullName: _nomeController.text,
        dateOfBirth: _converterDataParaAPI(_dataNascimentoController.text),
        gender: generoAPI,
        idNumber: _numeroDocumentoController.text,
        province: _provinciaSelecionada,
        district: null,
        address: null,
        phone: null,
        entityId: entityId,
        gradeId: gradeId,
        gradeLevel: _classeSelecionada,
        hasPriorDiagnosis: _diagnosticoPrevio == 'Sim',
        priorDiagnosisDescription: _isDiagnosticoDescricaoRequired()
            ? _descricaoDiagnosticoController.text
            : null,
        dataSharingConsent: _aceitaTermos,
      );

      if (response.containsKey('data')) {
        final childData = response['data'];
        final personData = childData['person'] ?? {};

        final novoEducando = EducandoData(
          nome: personData['full_name'] ?? _nomeController.text,
          status: 'Registado',
          statusColor: Colors.green,
          ultimaAtualizacao: 'agora mesmo',
          id: childData['id'] ?? '',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Educando registado com sucesso!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
          Navigator.pop(context, novoEducando);
        }
      } else {
        throw Exception('Resposta da API inválida');
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Erro ao registrar educando. Tente novamente.';

        if (e is ValidationException) {
          final errors = e.errors;
          errorMessage = errors.values.first.first.toString();
        } else if (e is ApiException) {
          errorMessage = e.message;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color.fromARGB(255, 31, 42, 68),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Registrar Educando',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color.fromARGB(255, 31, 42, 68),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 244, 250, 252),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[300]!, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dados do Educando',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: const Color.fromARGB(255, 31, 42, 68),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Preencha todas as informações abaixo (* campos obrigatórios)',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 24),

                      _buildTextField(
                        label: 'Nome Completo',
                        hint: 'Digite o nome completo do educando',
                        controller: _nomeController,
                        focusNode: _nomeFocusNode,
                        isFocused: _isNomeFocused,
                        error: _nomeError,
                        icon: Icons.person_outline,
                        required: true,
                      ),
                      const SizedBox(height: 16),

                      _buildDateField(),
                      const SizedBox(height: 16),

                      _buildGeneroField(),
                      const SizedBox(height: 16),

                      _buildDocumentoField(),
                      const SizedBox(height: 16),

                      _buildDropdownField(
                        label: 'Província',
                        value: _provinciaSelecionada,
                        hint: 'Selecione a província',
                        items: _provinciasMocambique,
                        onChanged: (value) {
                          setState(() {
                            _provinciaSelecionada = value;
                            if (_provinciaError != null) _provinciaError = null;
                          });
                        },
                        error: _provinciaError,
                        icon: Icons.location_on_outlined,
                        required: true,
                      ),
                      const SizedBox(height: 16),

                      _buildEscolaField(),
                      const SizedBox(height: 16),

                      _buildClasseField(),
                      const SizedBox(height: 16),

                      _buildDropdownField(
                        label: 'Indicação de Diagnóstico Prévio',
                        value: _diagnosticoPrevio,
                        hint: 'Selecione',
                        items: _diagnosticosPrevios,
                        onChanged: (value) {
                          setState(() {
                            _diagnosticoPrevio = value;
                            if (_diagnosticoPrevioError != null)
                              _diagnosticoPrevioError = null;
                            if (!_isDiagnosticoDescricaoRequired()) {
                              _descricaoDiagnosticoError = null;
                            }
                          });
                        },
                        error: _diagnosticoPrevioError,
                        icon: Icons.health_and_safety_outlined,
                        required: true,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField(
                        label: 'Descrição do Diagnóstico Prévio',
                        hint: _isDiagnosticoDescricaoRequired()
                            ? 'Descreva detalhadamente o diagnóstico'
                            : 'Descreva detalhadamente o diagnóstico (opcional)',
                        controller: _descricaoDiagnosticoController,
                        focusNode: _descricaoDiagnosticoFocusNode,
                        isFocused: _isDescricaoDiagnosticoFocused,
                        error: _descricaoDiagnosticoError,
                        icon: Icons.description_outlined,
                        maxLines: 3,
                        required: _isDiagnosticoDescricaoRequired(),
                      ),
                      const SizedBox(height: 16),

                      _buildTermsCheckbox(),
                      const SizedBox(height: 24),

                      Center(
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _registrarEducando,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromARGB(
                                255,
                                31,
                                42,
                                68,
                              ),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              elevation: 2,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Registrar Educando',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.arrow_forward, size: 16),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isFocused,
    required String? error,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool required = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            if (required)
              Text(
                ' *',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.red,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          height: maxLines > 1 ? null : 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isFocused
                  ? const Color(0xFFCE93D8)
                  : (error != null ? Colors.red : Colors.grey[300]!),
              width: isFocused ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  icon,
                  size: 18,
                  color: isFocused ? const Color(0xFFCE93D8) : Colors.grey[500],
                ),
              ),
              Expanded(
                child: TextField(
                  focusNode: focusNode,
                  controller: controller,
                  keyboardType: keyboardType,
                  maxLines: maxLines,
                  style: GoogleFonts.poppins(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: const TextStyle(
                      color: Color(0xFFBDBDBD),
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: maxLines > 1 ? 12 : 12,
                      horizontal: 0,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              error,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Data de Nascimento',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: _selecionarDataNascimento,
          child: Container(
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _isDataNascimentoFocused
                    ? const Color(0xFFCE93D8)
                    : (_dataNascimentoError != null
                          ? Colors.red
                          : Colors.grey[300]!),
                width: _isDataNascimentoFocused ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.cake_outlined,
                    size: 18,
                    color: _isDataNascimentoFocused
                        ? const Color(0xFFCE93D8)
                        : Colors.grey[500],
                  ),
                ),
                Expanded(
                  child: Text(
                    _dataNascimentoController.text.isEmpty
                        ? 'dd/mm/aaaa'
                        : _dataNascimentoController.text,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: _dataNascimentoController.text.isEmpty
                          ? const Color(0xFFBDBDBD)
                          : Colors.black,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: const Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_dataNascimentoError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              _dataNascimentoError!,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }

  Widget _buildGeneroField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Gênero',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _generoError != null ? Colors.red : Colors.grey[300]!,
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Radio<String>(
                        value: 'Masculino',
                        groupValue: _generoSelecionado,
                        onChanged: (value) {
                          setState(() {
                            _generoSelecionado = value;
                            if (_generoError != null) _generoError = null;
                          });
                        },
                        activeColor: const Color(0xFFCE93D8),
                      ),
                      Text(
                        'Masculino',
                        style: GoogleFonts.poppins(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Radio<String>(
                        value: 'Feminino',
                        groupValue: _generoSelecionado,
                        onChanged: (value) {
                          setState(() {
                            _generoSelecionado = value;
                            if (_generoError != null) _generoError = null;
                          });
                        },
                        activeColor: const Color(0xFFCE93D8),
                      ),
                      Text(
                        'Feminino',
                        style: GoogleFonts.poppins(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_generoError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              _generoError!,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required String hint,
    required List<String> items,
    required void Function(String?) onChanged,
    required String? error,
    required IconData icon,
    bool required = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            if (required)
              Text(
                ' *',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.red,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: error != null ? Colors.red : Colors.grey[300]!,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(icon, size: 18, color: Colors.grey[500]),
              ),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: value,
                    hint: Text(
                      hint,
                      style: TextStyle(color: Colors.grey[400], fontSize: 12),
                    ),
                    isExpanded: true,
                    items: items.map((item) {
                      return DropdownMenuItem<String>(
                        value: item,
                        child: Text(
                          item,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.black,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: onChanged,
                    icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    iconSize: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              error,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }

  Widget _buildEscolaField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Escola',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _escolaError != null ? Colors.red : Colors.grey[300]!,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.school_outlined,
                  size: 18,
                  color: Colors.grey[500],
                ),
              ),
              Expanded(
                child: _isLoadingEscolas
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _escolaSelecionada,
                          isExpanded: true,
                          hint: Text(
                            _erroEscolas != null
                                ? _erroEscolas!
                                : 'Selecione a escola',
                            style: TextStyle(
                              color: _erroEscolas != null
                                  ? Colors.red
                                  : Colors.grey[400],
                              fontSize: 12,
                            ),
                          ),
                          items: _escolas.map((escola) {
                            return DropdownMenuItem<String>(
                              value: escola['name'],
                              child: Text(
                                escola['name'],
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: _escolas.isEmpty
                              ? null
                              : (value) {
                                  setState(() {
                                    _escolaSelecionada = value;
                                    if (_escolaError != null)
                                      _escolaError = null;
                                  });
                                },
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.grey,
                          ),
                          iconSize: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 0),
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (_escolaError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              _escolaError!,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }

  Widget _buildClasseField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Classe',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _classeError != null ? Colors.red : Colors.grey[300]!,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.class_outlined,
                  size: 18,
                  color: Colors.grey[500],
                ),
              ),
              Expanded(
                child: _isLoadingClasses
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _classeSelecionada,
                          isExpanded: true,
                          hint: Text(
                            _erroClasses != null
                                ? _erroClasses!
                                : 'Selecione a classe',
                            style: TextStyle(
                              color: _erroClasses != null
                                  ? Colors.red
                                  : Colors.grey[400],
                              fontSize: 12,
                            ),
                          ),
                          items: _classes.map((classe) {
                            return DropdownMenuItem<String>(
                              value: classe['name'],
                              child: Text(
                                classe['name'],
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.black,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: _classes.isEmpty
                              ? null
                              : (value) {
                                  setState(() {
                                    _classeSelecionada = value;
                                    if (_classeError != null)
                                      _classeError = null;
                                  });
                                },
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.grey,
                          ),
                          iconSize: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 0),
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (_classeError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              _classeError!,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }

  Widget _buildDocumentoField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Documento de Identificação',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _tipoDocumentoError != null
                            ? Colors.red
                            : Colors.grey[300]!,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            Icons.assignment_outlined,
                            size: 18,
                            color: Colors.grey[500],
                          ),
                        ),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _tipoDocumentoSelecionado,
                              hint: Text(
                                'Tipo',
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 12,
                                ),
                              ),
                              isExpanded: true,
                              items: _tiposDocumento.map((tipo) {
                                return DropdownMenuItem<String>(
                                  value: tipo['value'],
                                  child: Text(
                                    tipo['label']!,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: Colors.black,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _tipoDocumentoSelecionado = value;
                                  if (_tipoDocumentoError != null)
                                    _tipoDocumentoError = null;
                                });
                              },
                              icon: const Icon(
                                Icons.arrow_drop_down,
                                color: Colors.grey,
                              ),
                              iconSize: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 0,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_tipoDocumentoError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 8),
                      child: Text(
                        _tipoDocumentoError!,
                        style: const TextStyle(color: Colors.red, fontSize: 10),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _isNumeroDocumentoFocused
                            ? const Color(0xFFCE93D8)
                            : (_numeroDocumentoError != null
                                  ? Colors.red
                                  : Colors.grey[300]!),
                        width: _isNumeroDocumentoFocused ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            Icons.numbers_outlined,
                            size: 18,
                            color: _isNumeroDocumentoFocused
                                ? const Color(0xFFCE93D8)
                                : Colors.grey[500],
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            focusNode: _numeroDocumentoFocusNode,
                            controller: _numeroDocumentoController,
                            keyboardType: TextInputType.text,
                            style: GoogleFonts.poppins(fontSize: 13),
                            decoration: const InputDecoration(
                              hintText: 'Número do documento',
                              hintStyle: TextStyle(
                                color: Color(0xFFBDBDBD),
                                fontSize: 12,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_numeroDocumentoError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 8),
                      child: Text(
                        _numeroDocumentoError!,
                        style: const TextStyle(color: Colors.red, fontSize: 10),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTermsCheckbox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Termos e Condições',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF333333),
              ),
            ),
            Text(
              ' *',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () {
            setState(() {
              _aceitaTermos = !_aceitaTermos;
              if (_aceitaTermos) {
                _termosError = null;
              }
            });
          },
          child: Container(
            width: double.infinity,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _aceitaTermos,
                        onChanged: (bool? value) {
                          setState(() {
                            _aceitaTermos = value ?? false;
                            if (_aceitaTermos) {
                              _termosError = null;
                            }
                          });
                        },
                        activeColor: const Color.fromARGB(255, 31, 42, 68),
                        checkColor: Colors.white,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'Autorizo a partilha e uso dos dados aqui inseridos para fins educacionais e de acompanhamento do educando',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: const Color(0xFF333333),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: DashedBorderPainterRegister(
                      color: _termosError != null
                          ? Colors.red
                          : const Color(0xFFCE93D8),
                      strokeWidth: 1.5,
                      dashPattern: const [6, 4],
                      borderRadius: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_termosError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              _termosError!,
              style: const TextStyle(color: Colors.red, fontSize: 10),
            ),
          ),
      ],
    );
  }
}

class DashedBorderPainterRegister extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;
  final double borderRadius;

  DashedBorderPainterRegister({
    required this.color,
    required this.strokeWidth,
    required this.dashPattern,
    this.borderRadius = 8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    final path = Path()..addRRect(rrect);

    final metrics = path.computeMetrics().toList();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final startDistance = distance;
        final endDistance = (distance + dashPattern[0]) > metric.length
            ? metric.length
            : distance + dashPattern[0];

        final extractPath = metric.extractPath(startDistance, endDistance);
        canvas.drawPath(extractPath, paint);

        distance += dashPattern[0] + dashPattern[1];
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
