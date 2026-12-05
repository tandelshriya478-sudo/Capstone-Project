import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:society_management_app/core/constants/app_constants.dart';
import 'package:society_management_app/services/ai_service.dart';
import 'package:society_management_app/services/api_client.dart';
import 'package:society_management_app/services/society_state.dart';

void main() {
  test('ApiClient sends Bearer Firebase ID token and parses FastAPI responses', () async {
    String? capturedAuthHeader;
    final mockHttp = MockClient((request) async {
      capturedAuthHeader = request.headers['Authorization'];
      if (request.url.path == AppConstants.aiComplaintClassifierEndpoint) {
        return http.Response(
          jsonEncode({
            'predictedCategory': 'plumbing',
            'standardCategory': 'Plumbing',
            'categoryConfidence': 0.91,
            'predictedPriority': 'high',
            'priorityConfidence': 0.87,
            'modelNotice': 'Evaluated on synthetic dataset',
          }),
          200,
        );
      }
      if (request.url.path == AppConstants.aiChatbotEndpoint) {
        return http.Response(
          jsonEncode({
            'reply': 'flat A-402 has 1 unpaid maintenance bill totaling Rs. 4500.00.',
            'intent': 'maintenance_dues',
            'confidence': 0.92,
            'suggestedActionLabel': 'View Accounts',
            'suggestedRouteKey': 'accounts',
            'preprocessedTokens': ['mainten', 'due'],
          }),
          200,
        );
      }
      if (request.url.path == AppConstants.apiBillingElectricity) {
        return http.Response(
          jsonEncode([
            {
              'id': 'elec_1',
              'flatNumber': 'A-402',
              'unitsConsumed': 250.0,
              'amount': 2100.0,
              'isPaid': false,
            }
          ]),
          200,
        );
      }
      if (request.url.path == AppConstants.apiChatMessages ||
          request.url.path == AppConstants.apiNotifications) {
        return http.Response(jsonEncode([]), 200);
      }
      if (request.url.path == AppConstants.apiAnalyticsSummary) {
        return http.Response(
          jsonEncode({'societyId': 'AHCHS001', 'complaints': {'total': 3}}),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final api = ApiClient(baseUrl: 'http://127.0.0.1:8000', httpClient: mockHttp);
    api.setIdToken('firebase-test-jwt');

    final state = SocietyState(apiClient: api);
    final cls = await state.classifyComplaintRemote(
      'Bathroom leak',
      'Urgent water seepage from main valve',
    );
    expect(capturedAuthHeader, 'Bearer firebase-test-jwt');
    expect(cls.category, ComplaintCategory.plumbing);
    expect(cls.priority, ComplaintPriority.high);

    final chat = await state.sendAiChatRemote('What is my maintenance due?');
    expect(chat.text, contains('4500.00'));
    expect(chat.suggestedRouteKey, 'accounts');

    await state.syncSocietyDataFromBackend();
    expect(state.remoteElectricityBills.length, 1);
    expect(state.remoteElectricityBills.first['amount'], 2100.0);
    expect(state.remoteAnalyticsSummary?['societyId'], 'AHCHS001');

    state.dispose();
  });

  test('AiService remote classifier gracefully falls back offline without token', () async {
    final api = ApiClient(baseUrl: 'http://127.0.0.1:8000');
    final res = await AiService.predictComplaintRemote(
      api,
      'Water tap leaking',
      'Pipe dripping urgently',
    );
    expect(res.category, ComplaintCategory.plumbing);
    expect(res.priority, ComplaintPriority.high);
    api.dispose();
  });
}
