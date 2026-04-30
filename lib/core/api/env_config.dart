import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  static String get baseUrl {
    final url = dotenv.env['API_BASE_URL'];
    if (url == null || url.isEmpty) {
      throw Exception('API_BASE_URL não configurada no arquivo .env');
    }
    return url;
  }

  static int get timeout {
    final timeoutStr = dotenv.env['API_TIMEOUT'];
    if (timeoutStr == null || timeoutStr.isEmpty) {
      return 30; // valor padrão
    }
    return int.tryParse(timeoutStr) ?? 30;
  }
}
