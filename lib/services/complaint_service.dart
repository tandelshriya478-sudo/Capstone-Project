import '../models/complaint_model.dart';
import 'api_client.dart';
import 'remote_mappers.dart';

/// Complaint service wrapper backed by FastAPI `/api/v1/complaints` & ML endpoints.
class ComplaintService {
  final ApiClient _client;

  ComplaintService(this._client);

  Future<List<ComplaintModel>> fetchComplaints() async {
    final rows = await _client.listComplaints();
    return rows.map(RemoteMappers.parseComplaint).toList();
  }

  Future<ComplaintModel> submitComplaint(Map<String, dynamic> payload) async {
    final raw = await _client.createComplaint(payload);
    return RemoteMappers.parseComplaint(raw);
  }

  Future<ComplaintModel> updateComplaint(
    String complaintId,
    Map<String, dynamic> payload,
  ) async {
    final raw = await _client.updateComplaint(complaintId, payload);
    return RemoteMappers.parseComplaint(raw);
  }

  Future<Map<String, dynamic>> classifyComplaint({
    required String title,
    required String description,
  }) =>
      _client.classifyComplaint(title: title, description: description);
}
