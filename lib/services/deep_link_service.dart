import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:app_links/app_links.dart';
import 'package:uno/core/api/api_service.dart';

class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  final ApiService _apiService = ApiService();
  late final AppLinks _appLinks;

  StreamSubscription? _linkSubscription;

  Future<void> init() async {
    _appLinks = AppLinks();

    // Escutar links quando o app está aberto
    _linkSubscription = _appLinks.uriLinkStream.listen((Uri uri) {
      _handleDeepLink(uri);
    });

    // Verificar link inicial (app fechado e aberto via link)
    final initialLink = await _appLinks.getInitialLink();
    if (initialLink != null) {
      _handleDeepLink(initialLink);
    }
  }

  void _handleDeepLink(Uri uri) {
    debugPrint('🔗 Deep link recebido: $uri');

    // Verificar se é o endpoint de verificação de email
    if (uri.path.contains('/verify-email')) {
      // Extrair parâmetros
      final id = uri.queryParameters['id'];
      final hash = uri.queryParameters['hash'];
      final signature = uri.queryParameters['signature'];
      final expires = uri.queryParameters['expires'];

      if (id != null && hash != null && signature != null && expires != null) {
        _verifyEmail(id, hash, signature, expires);
      } else {
        debugPrint('❌ Parâmetros de verificação faltando');
      }
    }
  }

  Future<void> _verifyEmail(
    String id,
    String hash,
    String signature,
    String expires,
  ) async {
    try {
      debugPrint('📧 Verificando email...');

      await _apiService.verifyEmail(
        id: id,
        hash: hash,
        signature: signature,
        expires: expires,
      );

      debugPrint('✅ Email verificado com sucesso!');

      // Mostrar mensagem de sucesso (usando navigator global ou callback)
      // Você pode usar um GlobalKey<NavigatorState> ou um stream
    } catch (e) {
      debugPrint('❌ Erro ao verificar email: $e');
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
