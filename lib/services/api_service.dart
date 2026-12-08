import '../core/constants/app_constants.dart';
import 'api_client.dart';

/// Shared HTTP API service wrapper delegating to [ApiClient].
class ApiService {
  final ApiClient client;

  ApiService({ApiClient? client, String? baseUrl})
      : client = client ?? ApiClient(baseUrl: baseUrl ?? AppConstants.apiBaseUrl);

  String get baseUrl => client.baseUrl;
  bool get hasToken => client.hasToken;

  void setAuthToken(String? token) => client.setIdToken(token);

  Future<Map<String, dynamic>> healthCheck() => client.checkHealth();

  void dispose() => client.dispose();
}
