import '../models/user_model.dart';
import 'api_client.dart';
import 'remote_mappers.dart';

/// Resident & Member directory/approval service backed by FastAPI `/api/v1/members`.
class ResidentService {
  final ApiClient _client;

  ResidentService(this._client);

  Future<List<UserModel>> fetchResidents() async {
    final rows = await _client.listResidents();
    return rows.map(RemoteMappers.parseUser).toList();
  }

  Future<List<UserModel>> fetchCommitteeMembers() async {
    final rows = await _client.listCommittee();
    return rows.map(RemoteMappers.parseUser).toList();
  }

  Future<List<Map<String, dynamic>>> fetchApprovalRequests() =>
      _client.listApprovalRequests();

  Future<UserModel> reviewResident(String userId, {required bool approve}) async {
    final raw = await _client.reviewResident(userId, approve);
    return RemoteMappers.parseUser(raw);
  }

  Future<UserModel> promoteResident(
    String residentId,
    Map<String, dynamic> payload,
  ) async {
    final raw = await _client.promoteResident(residentId, payload);
    return RemoteMappers.parseUser(raw);
  }
}
