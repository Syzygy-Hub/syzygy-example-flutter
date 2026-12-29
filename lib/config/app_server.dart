import '../demo/demo_backend.dart';
import 'app_config.dart';

/// The server the app talks to: the demo backend, or the configured address.
class AppServer {
  AppServer(AppConfig config, {required this.isDemo})
    : baseUrl = isDemo
          ? DemoBackend.baseUrl
          : config.hasUsableBaseUrl
          ? config.apiBaseUrl
          : '';

  final bool isDemo;

  /// Without a trailing slash. Empty when there is no usable address.
  final String baseUrl;

  bool get isConfigured => baseUrl.isNotEmpty;

  /// Text shown to the user.
  String get description => isDemo
      ? 'Demo'
      : isConfigured
      ? baseUrl
      : 'Not configured';
}
