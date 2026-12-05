import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';

class SocietyApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;

  const SocietyApiException({
    required this.statusCode,
    required this.message,
    this.code,
  });

  @override
  String toString() => 'SocietyApiException($statusCode): $message';
}

/// REST API client connecting Flutter to the Python FastAPI backend.
class ApiClient {
  final String baseUrl;
  final http.Client _http;
  String? _idToken;

  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : baseUrl = (baseUrl ?? AppConstants.apiBaseUrl).replaceAll(RegExp(r'/$'), ''),
        _http = httpClient ?? http.Client();

  bool get hasToken => _idToken != null && _idToken!.isNotEmpty;

  void setIdToken(String? token) {
    _idToken = token;
  }

  Map<String, String> _headers({bool auth = true}) {
    final map = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth && hasToken) {
      map['Authorization'] = 'Bearer $_idToken';
    }
    return map;
  }

  dynamic _decodeResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    String message = 'Request failed with status ${response.statusCode}';
    String? code;
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final detail = body['detail'];
        if (detail is Map<String, dynamic>) {
          message = detail['message']?.toString() ?? message;
          code = detail['code']?.toString();
        } else if (detail != null) {
          message = detail.toString();
        }
      }
    } catch (_) {
      // Keep fallback message
    }
    throw SocietyApiException(
      statusCode: response.statusCode,
      message: message,
      code: code,
    );
  }

  Future<Map<String, dynamic>> getJson(String path, {bool auth = true}) async {
    final res = await _http.get(
      Uri.parse('$baseUrl$path'),
      headers: _headers(auth: auth),
    );
    return (_decodeResponse(res) as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> getList(String path, {bool auth = true}) async {
    final res = await _http.get(
      Uri.parse('$baseUrl$path'),
      headers: _headers(auth: auth),
    );
    final data = _decodeResponse(res);
    if (data is! List) return const [];
    return data.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final res = await _http.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers(auth: auth),
      body: jsonEncode(body),
    );
    final decoded = _decodeResponse(res);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> postJsonList(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final res = await _http.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers(auth: auth),
      body: jsonEncode(body),
    );
    final decoded = _decodeResponse(res);
    if (decoded is! List) return const [];
    return decoded.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final res = await _http.patch(
      Uri.parse('$baseUrl$path'),
      headers: _headers(auth: auth),
      body: jsonEncode(body),
    );
    final decoded = _decodeResponse(res);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  Future<void> delete(String path, {bool auth = true}) async {
    final res = await _http.delete(
      Uri.parse('$baseUrl$path'),
      headers: _headers(auth: auth),
    );
    _decodeResponse(res);
  }

  // -------------------- HEALTH & AUTH --------------------

  Future<Map<String, dynamic>> checkHealth() => getJson('/health', auth: false);

  Future<Map<String, dynamic>> registerSociety(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAuthRegisterSociety, payload, auth: false);

  Future<Map<String, dynamic>> registerResident(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAuthRegisterResident, payload, auth: false);

  Future<Map<String, dynamic>> sessionSync() =>
      postJson(AppConstants.apiAuthSessionSync, const {});

  Future<Map<String, dynamic>> reviewResident(String userId, bool approve) =>
      postJson('/api/v1/members/residents/$userId/review', {'approve': approve});

  // -------------------- DOMAIN COLLECTIONS --------------------

  Future<List<Map<String, dynamic>>> listAnnouncements() =>
      getList(AppConstants.apiAnnouncements);

  Future<Map<String, dynamic>> createAnnouncement(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAnnouncements, payload);

  Future<List<Map<String, dynamic>>> listComplaints() =>
      getList(AppConstants.apiComplaints);

  Future<Map<String, dynamic>> createComplaint(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiComplaints, payload);

  Future<Map<String, dynamic>> updateComplaint(
          String id, Map<String, dynamic> payload) =>
      patchJson('${AppConstants.apiComplaints}/$id', payload);

  Future<List<Map<String, dynamic>>> listMaintenanceDues() =>
      getList(AppConstants.apiBillingMaintenance);

  Future<Map<String, dynamic>> payMaintenanceDue(String dueId) =>
      postJson('${AppConstants.apiBillingMaintenance}/$dueId/pay', const {});

  Future<List<Map<String, dynamic>>> listElectricityBills() =>
      getList(AppConstants.apiBillingElectricity);

  Future<Map<String, dynamic>> payElectricityBill(String billId) =>
      postJson('${AppConstants.apiBillingElectricity}/$billId/pay', const {});

  Future<List<Map<String, dynamic>>> listCommunityMessages({String roomId = 'general'}) =>
      getList('${AppConstants.apiChatMessages}?room_id=$roomId');

  Future<Map<String, dynamic>> postCommunityMessage({
    required String text,
    String roomId = 'general',
  }) =>
      postJson(AppConstants.apiChatMessages, {'roomId': roomId, 'text': text});

  Future<List<Map<String, dynamic>>> listNotifications() =>
      getList(AppConstants.apiNotifications);

  Future<Map<String, dynamic>> getAnalyticsSummary() =>
      getJson(AppConstants.apiAnalyticsSummary);

  // -------------------- AI / ML & NLP --------------------

  Future<Map<String, dynamic>> classifyComplaint({
    required String title,
    required String description,
  }) =>
      postJson(AppConstants.aiComplaintClassifierEndpoint, {
        'title': title,
        'description': description,
      });

  Future<Map<String, dynamic>> sendAiChat({
    required String message,
    String language = 'english',
  }) =>
      postJson(AppConstants.aiChatbotEndpoint, {
        'message': message,
        'language': language,
      });

  Future<List<Map<String, dynamic>>> searchDocuments(String query) =>
      postJsonList(AppConstants.aiDocSearchEndpoint, {'query': query});

  void dispose() {
    _http.close();
  }
}
