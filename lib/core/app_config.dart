import 'package:flutter/foundation.dart';

/// Runtime configuration.
///
/// Override the API location with
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000`.
/// Without it, the Android emulator uses its host alias (10.0.2.2) and every
/// other target uses localhost.
class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  factory AppConfig.fromEnvironment() {
    const defined = String.fromEnvironment('API_BASE_URL');
    return AppConfig(
      apiBaseUrl: Uri.parse(defined.isNotEmpty ? defined : _platformDefault()),
    );
  }

  final Uri apiBaseUrl;

  static String _platformDefault() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }
}
