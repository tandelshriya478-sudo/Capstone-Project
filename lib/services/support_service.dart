import '../models/support_model.dart';
import 'api_client.dart';
import 'remote_mappers.dart';

/// Help & Support tickets + Voice Messages service backed by FastAPI `/api/v1/support`.
class SupportService {
  final ApiClient _client;

  SupportService(this._client);

  Future<List<SupportIssueModel>> fetchIssues() async {
    final rows = await _client.listSupportIssues();
    return rows.map(RemoteMappers.parseSupportIssue).toList();
  }

  Future<SupportIssueModel> createIssue(Map<String, dynamic> payload) async {
    final raw = await _client.createSupportIssue(payload);
    return RemoteMappers.parseSupportIssue(raw);
  }

  Future<SupportIssueModel> updateIssue(
    String issueId,
    Map<String, dynamic> payload,
  ) async {
    final raw = await _client.updateSupportIssue(issueId, payload);
    return RemoteMappers.parseSupportIssue(raw);
  }

  Future<List<VoiceMessageModel>> fetchVoiceMessages({String? roomId}) async {
    final rows = await _client.listVoiceMessages(roomId: roomId);
    return rows.map(RemoteMappers.parseVoiceMessage).toList();
  }

  Future<VoiceMessageModel> createVoiceMessage(
    Map<String, dynamic> payload,
  ) async {
    final raw = await _client.createVoiceMessage(payload);
    return RemoteMappers.parseVoiceMessage(raw);
  }

  Future<void> deleteVoiceMessage(String messageId) =>
      _client.deleteVoiceMessage(messageId);
}
