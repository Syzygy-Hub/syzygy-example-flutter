import '../demo/demo_backend.dart';
import 'app_config.dart';

/// The server the app talks to: the demo backend, or the configured address.
class AppServer {
  AppServer(AppConfig config, {required this.isDemo})
    : baseUrl = isDemo
          ? DemoBackend.baseUrl
          : config.hasUsableBaseUrl
          ? config.apiBaseUrl
          : '',
      isSecure = isDemo || config.hasSecureBaseUrl;

  final bool isDemo;

  /// Without a trailing slash. Empty when there is no usable address.
  final String baseUrl;

  /// Whether [baseUrl] is https, so the session's tokens may be sent to it.
  final bool isSecure;

  bool get isConfigured => baseUrl.isNotEmpty;

  /// Text shown to the user.
  String get description => isDemo
      ? 'Demo'
      : isConfigured
      ? baseUrl
      : 'Not configured';
}
