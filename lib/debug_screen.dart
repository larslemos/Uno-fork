import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:uno/core/api/env_config.dart';
import 'package:uno/core/api/api_service.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  String debugInfo = '';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkConfig();
  }

  void _checkConfig() {
    debugInfo = '';

    // Verificar .env
    _addLog('=== VERIFICANDO CONFIGURAÇÃO ===');
    _addLog('');

    // API_BASE_URL
    try {
      final baseUrl = EnvConfig.baseUrl;
      _addLog('✅ API_BASE_URL carregada: $baseUrl');
    } catch (e) {
      _addLog('❌ API_BASE_URL: $e');
    }

    // API_TIMEOUT
    try {
      final timeout = EnvConfig.timeout;
      _addLog('✅ API_TIMEOUT carregada: $timeout segundos');
    } catch (e) {
      _addLog('❌ API_TIMEOUT: $e');
    }

    // MOBILE_API_KEY
    try {
      final key = EnvConfig.mobileApiKey;
      final displayKey = key.length > 20
          ? '${key.substring(0, 10)}...${key.substring(key.length - 10)}'
          : key;
      _addLog('✅ MOBILE_API_KEY carregada: $displayKey');
      _addLog('   Comprimento: ${key.length} caracteres');
    } catch (e) {
      _addLog('❌ MOBILE_API_KEY: $e');
    }

    // Verificar .env raw
    _addLog('');
    _addLog('=== VERIFICANDO .env RAW ===');
    _addLog('');

    final envData = dotenv.env;
    _addLog('Variáveis carregadas: ${envData.length}');
    envData.forEach((key, value) {
      if (key.startsWith('API') || key.startsWith('MOBILE')) {
        final display = value.length > 30
            ? '${value.substring(0, 20)}...'
            : value;
        _addLog('$key = $display');
      }
    });

    setState(() {});
  }

  void _addLog(String message) {
    debugInfo += '$message\n';
    debugPrint('DEBUG: $message');
  }

  Future<void> _testConnection() async {
    setState(() {
      isLoading = true;
      debugInfo = '';
    });

    _addLog('=== TESTANDO CONEXÃO ===');
    _addLog('');

    try {
      final apiService = ApiService();

      _addLog('📡 Fazendo requisição para /api/health...');
      final testKey = EnvConfig.mobileApiKey;
      _addLog('   Chave sendo enviada: ${testKey.substring(0, 10)}...');

      final response = await apiService.testApiKey();

      _addLog('');
      if (response) {
        _addLog('✅ SUCESSO! A chave de API é válida!');
      } else {
        _addLog('❌ FALHA! A chave de API foi rejeitada pelo servidor.');
      }
    } catch (e) {
      _addLog('');
      _addLog('❌ ERRO ao testar conexão:');
      _addLog('   $e');
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<void> _testLogin() async {
    setState(() {
      isLoading = true;
      debugInfo = '';
    });

    _addLog('=== TESTANDO LOGIN ===');
    _addLog('');
    _addLog('📧 Email: teste@teste.com');
    _addLog('🔐 Senha: Teste01');
    _addLog('');
    _addLog('Enviando requisição...');

    try {
      final apiService = ApiService();
      final response = await apiService.login(
        identifier: 'teste@gmail.com',
        password: 'Teste01',
      );

      _addLog('');
      _addLog('✅ SUCESSO NO LOGIN!');
      _addLog('');
      _addLog('📦 Resposta:');
      _addLog(response.toString());
    } catch (e) {
      _addLog('');
      _addLog('❌ ERRO:');
      _addLog('   $e');
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔧 Debug Console'),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logs
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[700]!),
                ),
                child: SelectableText(
                  debugInfo.isEmpty
                      ? 'Clique em um botão para começar...'
                      : debugInfo,
                  style: GoogleFonts.robotoMono(
                    color: Colors.greenAccent,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Buttons
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: isLoading ? null : _checkConfig,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Verificar Config'),
                  ),
                  ElevatedButton.icon(
                    onPressed: isLoading ? null : _testConnection,
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Testar Conexão'),
                  ),
                  ElevatedButton.icon(
                    onPressed: isLoading ? null : _testLogin,
                    icon: const Icon(Icons.login),
                    label: const Text('Testar Login'),
                  ),
                ],
              ),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
