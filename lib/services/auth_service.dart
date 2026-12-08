import 'api_client.dart';

/// Authentication service wrapper around FastAPI `/api/v1/auth` & society verification endpoints.
class AuthService {
  final ApiClient _client;

  AuthService(this._client);

  Future<Map<String, dynamic>> registerSociety(Map<String, dynamic> payload) =>
      _client.registerSociety(payload);

  Future<Map<String, dynamic>> registerResident(Map<String, dynamic> payload) =>
      _client.registerResident(payload);

  Future<Map<String, dynamic>> registerCommittee(Map<String, dynamic> payload) =>
      _client.registerCommitteeApplicant(payload);

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) =>
      _client.loginLocal(identifier: identifier, password: password);

  Future<Map<String, dynamic>> residentCodeLogin(String residentCode) =>
      _client.residentCodeLogin(residentCode);

  Future<Map<String, dynamic>> verifySocietyInvite({
    required String societyId,
    required String inviteCode,
  }) =>
      _client.verifySocietyInvite(societyId: societyId, inviteCode: inviteCode);

  Future<Map<String, dynamic>> syncSession() => _client.sessionSync();
}
