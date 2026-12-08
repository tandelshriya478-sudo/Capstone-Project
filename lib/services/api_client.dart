import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';

class SocietyApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  final bool hasStructuredBody;

  const SocietyApiException({
    required this.statusCode,
    required this.message,
    this.code,
    this.hasStructuredBody = false,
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
    bool hasStructuredBody = false;
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final detail = body['detail'];
        if (detail is Map<String, dynamic>) {
          message = detail['message']?.toString() ?? message;
          code = detail['code']?.toString();
          hasStructuredBody = true;
        } else if (detail != null) {
          message = detail.toString();
          hasStructuredBody = true;
        }
      }
    } catch (_) {
      // Keep fallback message
    }
    throw SocietyApiException(
      statusCode: response.statusCode,
      message: message,
      code: code,
      hasStructuredBody: hasStructuredBody,
    );
  }

  static const Duration _timeout = Duration(seconds: 4);

  Future<Map<String, dynamic>> getJson(String path, {bool auth = true}) async {
    final res = await _http
        .get(Uri.parse('$baseUrl$path'), headers: _headers(auth: auth))
        .timeout(_timeout);
    return (_decodeResponse(res) as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> getList(String path, {bool auth = true}) async {
    final res = await _http
        .get(Uri.parse('$baseUrl$path'), headers: _headers(auth: auth))
        .timeout(_timeout);
    final data = _decodeResponse(res);
    if (data is! List) return const [];
    return data.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final res = await _http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(auth: auth),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(res);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> postJsonList(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final res = await _http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(auth: auth),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(res);
    if (decoded is! List) return const [];
    return decoded.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final res = await _http
        .patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers(auth: auth),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(res);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  Future<void> delete(String path, {bool auth = true}) async {
    final res = await _http
        .delete(Uri.parse('$baseUrl$path'), headers: _headers(auth: auth))
        .timeout(_timeout);
    _decodeResponse(res);
  }

  // -------------------- HEALTH, AUTH & MEMBERS --------------------

  Future<Map<String, dynamic>> checkHealth() => getJson('/health', auth: false);

  Future<Map<String, dynamic>> lookupSocietyPublic(String societyId) =>
      getJson('/api/v1/societies/${Uri.encodeComponent(societyId.trim().toUpperCase())}/public',
          auth: false);

  Future<Map<String, dynamic>> getCurrentSociety() =>
      getJson('/api/v1/societies/current');

  Future<Map<String, dynamic>> registerSociety(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAuthRegisterSociety, payload, auth: false);

  Future<Map<String, dynamic>> registerResident(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAuthRegisterResident, payload, auth: false);

  Future<Map<String, dynamic>> residentCodeLogin(String residentCode) =>
      postJson(
        AppConstants.apiAuthResidentCodeLogin,
        {'residentCode': residentCode.trim().toUpperCase()},
        auth: false,
      );

  Future<Map<String, dynamic>> verifySocietyInvite({
    required String societyId,
    required String inviteCode,
  }) =>
      postJson(
        '/api/v1/societies/verify-invite',
        {
          'societyId': societyId.trim().toUpperCase(),
          'inviteCode': inviteCode.trim().toUpperCase(),
        },
        auth: false,
      );

  Future<Map<String, dynamic>> registerCommitteeApplicant(
          Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAuthRegisterCommittee, payload, auth: false);

  Future<Map<String, dynamic>> regenerateInviteCode() =>
      postJson('/api/v1/societies/current/regenerate-invite-code', const {});

  Future<List<Map<String, dynamic>>> listCommitteeApplicants() =>
      getList('/api/v1/members/committee-applicants');

  Future<Map<String, dynamic>> reviewCommitteeApplicant(
          String applicantId, Map<String, dynamic> payload) =>
      postJson('/api/v1/members/committee-applicants/$applicantId/review', payload);
  Future<Map<String, dynamic>> loginLocal({
    required String identifier,
    required String password,
  }) =>
      postJson(
        '/api/v1/auth/login',
        {'identifier': identifier, 'password': password},
        auth: false,
      );

  Future<Map<String, dynamic>> sessionSync() =>
      postJson(AppConstants.apiAuthSessionSync, const {});

  Future<List<Map<String, dynamic>>> listResidents() =>
      getList('/api/v1/members/residents');

  Future<Map<String, dynamic>> reviewResident(String userId, bool approve) =>
      postJson('/api/v1/members/residents/$userId/review', {'approve': approve});

  Future<List<Map<String, dynamic>>> listCommittee() =>
      getList('/api/v1/members/committee');

  Future<Map<String, dynamic>> reviewCommitteeMember(
          String memberId, bool approve) =>
      postJson('/api/v1/members/committee/$memberId/review',
          {'approve': approve});

  Future<List<Map<String, dynamic>>> listApprovalRequests() =>
      getList('/api/v1/members/approval-requests');

  Future<Map<String, dynamic>> addCommitteeMember(Map<String, dynamic> payload) =>
      postJson('/api/v1/members/committee', payload);

  Future<Map<String, dynamic>> promoteResident(
          String residentId, Map<String, dynamic> payload) =>
      postJson('/api/v1/members/committee/promote/$residentId', payload);

  Future<Map<String, dynamic>> updateCommitteePermissions(
          String memberId, Map<String, dynamic> payload) =>
      patchJson('/api/v1/members/committee/$memberId/permissions', payload);

  // -------------------- DOMAIN COLLECTIONS --------------------

  Future<List<Map<String, dynamic>>> listAnnouncements() =>
      getList(AppConstants.apiAnnouncements);

  Future<Map<String, dynamic>> createAnnouncement(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiAnnouncements, payload);

  Future<Map<String, dynamic>> updateAnnouncement(
          String id, Map<String, dynamic> payload) =>
      patchJson('${AppConstants.apiAnnouncements}/$id', payload);

  Future<void> deleteAnnouncement(String id) =>
      delete('${AppConstants.apiAnnouncements}/$id');

  Future<List<Map<String, dynamic>>> listDocuments() =>
      getList(AppConstants.apiDocuments);

  Future<Map<String, dynamic>> createDocument(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiDocuments, payload);

  Future<void> deleteDocument(String id) =>
      delete('${AppConstants.apiDocuments}/$id');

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

  Future<Map<String, dynamic>> toggleMaintenanceDue(String dueId) =>
      patchJson('${AppConstants.apiBillingMaintenance}/$dueId/toggle', const {});

  Future<List<Map<String, dynamic>>> listTransactions() =>
      getList(AppConstants.apiBillingTransactions);

  Future<Map<String, dynamic>> addTransaction(Map<String, dynamic> payload) =>
      postJson(AppConstants.apiBillingTransactions, payload);

  Future<List<Map<String, dynamic>>> listParkingSlots() =>
      getList('/api/v1/services/parking');

  Future<Map<String, dynamic>> createParkingSlot(Map<String, dynamic> payload) =>
      postJson('/api/v1/services/parking', payload);

  Future<Map<String, dynamic>> allocateParkingSlot(
          String slotId, Map<String, dynamic> payload) =>
      patchJson('/api/v1/services/parking/$slotId/allocate', payload);

  Future<List<Map<String, dynamic>>> listWorkers() =>
      getList('/api/v1/services/workers');

  Future<Map<String, dynamic>> registerWorker(Map<String, dynamic> payload) =>
      postJson('/api/v1/services/workers', payload);

  Future<Map<String, dynamic>> verifyWorker(String workerId) =>
      patchJson('/api/v1/services/workers/$workerId/verify', const {});

  Future<Map<String, dynamic>> checkinWorker(String workerId) =>
      postJson('/api/v1/services/workers/$workerId/attendance', const {});

  Future<void> deleteWorker(String workerId) =>
      delete('/api/v1/services/workers/$workerId');

  Future<List<Map<String, dynamic>>> listProperties() =>
      getList('/api/v1/services/properties');

  Future<Map<String, dynamic>> createProperty(Map<String, dynamic> payload) =>
      postJson('/api/v1/services/properties', payload);

  Future<Map<String, dynamic>> togglePropertyApproval(String id) =>
      patchJson('/api/v1/services/properties/$id/approve', const {});

  Future<Map<String, dynamic>> togglePropertyAvailability(String id) =>
      patchJson('/api/v1/services/properties/$id/availability', const {});

  Future<void> deleteProperty(String id) =>
      delete('/api/v1/services/properties/$id');

  Future<List<Map<String, dynamic>>> listStaff() =>
      getList('/api/v1/services/staff');

  Future<Map<String, dynamic>> addStaff(Map<String, dynamic> payload) =>
      postJson('/api/v1/services/staff', payload);

  Future<Map<String, dynamic>> toggleStaffDuty(String id) =>
      patchJson('/api/v1/services/staff/$id/duty', const {});

  Future<void> deleteStaff(String id) =>
      delete('/api/v1/services/staff/$id');

  Future<List<Map<String, dynamic>>> listEmergencyContacts() =>
      getList('/api/v1/services/emergency-contacts');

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

  Future<List<Map<String, dynamic>>> listSupportIssues() =>
      getList(AppConstants.apiSupportIssues);

  Future<Map<String, dynamic>> createSupportIssue(
    Map<String, dynamic> payload,
  ) =>
      postJson(AppConstants.apiSupportIssues, payload);

  Future<Map<String, dynamic>> updateSupportIssue(
    String issueId,
    Map<String, dynamic> payload,
  ) =>
      patchJson('${AppConstants.apiSupportIssues}/$issueId', payload);

  Future<List<Map<String, dynamic>>> listVoiceMessages({String? roomId}) {
    final query = roomId != null && roomId.isNotEmpty
        ? '?roomId=${Uri.encodeQueryComponent(roomId)}'
        : '';
    return getList('${AppConstants.apiSupportVoiceMessages}$query');
  }

  Future<Map<String, dynamic>> createVoiceMessage(
    Map<String, dynamic> payload,
  ) =>
      postJson(AppConstants.apiSupportVoiceMessages, payload);

  Future<void> deleteVoiceMessage(String messageId) =>
      delete('${AppConstants.apiSupportVoiceMessages}/$messageId');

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
