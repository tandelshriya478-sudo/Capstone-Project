import '../models/announcement_model.dart';
import 'api_client.dart';
import 'remote_mappers.dart';

/// Notice & Announcements service wrapper backed by FastAPI `/api/v1/announcements`.
class NoticeService {
  final ApiClient _client;

  NoticeService(this._client);

  Future<List<AnnouncementModel>> fetchNotices() async {
    final rows = await _client.listAnnouncements();
    return rows.map(RemoteMappers.parseAnnouncement).toList();
  }

  Future<AnnouncementModel> createNotice(Map<String, dynamic> payload) async {
    final raw = await _client.createAnnouncement(payload);
    return RemoteMappers.parseAnnouncement(raw);
  }

  Future<AnnouncementModel> updateNotice(
    String noticeId,
    Map<String, dynamic> payload,
  ) async {
    final raw = await _client.updateAnnouncement(noticeId, payload);
    return RemoteMappers.parseAnnouncement(raw);
  }

  Future<void> deleteNotice(String noticeId) =>
      _client.deleteAnnouncement(noticeId);
}
