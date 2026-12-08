import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Application-wide constants and future backend integration placeholders.
///
/// NOTE: Frontend-only build using realistic dummy data.
/// When integrating the backend later:
/// - Replace dummy auth with Firebase Authentication
/// - Map models to Firebase Firestore collections listed below
/// - Upload/fetch MOM, AGM & Event files via Firebase Storage
/// - Wire push alerts to Firebase Cloud Messaging (FCM)
/// - Connect AI Assistant & Document Search to Python (Scikit-learn / NLTK) APIs
class AppConstants {
  AppConstants._();

  static const String appName = 'SocietyAI';
  static const String appTagline = 'Smart Co-operative Society Management';
  static const String authTagline = 'Your Society, Connected.';
  static const String defaultSocietyId = 'AHCHS001';
  static const String defaultCommitteeInviteCode = 'AZH-CMT-2026';
  static const String societyName = 'Azure Heights Co-op Housing Society';
  static const String societyAddress = 'Sector 18, Kharghar, Navi Mumbai - 410210';
  static const String societyRegNo = 'MH/NM/HSG/2021/48291';
  static const List<String> committeeDesignations = [
    'Chairman',
    'Vice Chairman',
    'Secretary',
    'Treasurer',
    'Committee Member',
  ];

  // Firebase Firestore collection names
  static const String colSocieties = 'societies';
  static const String colUsers = 'users';
  static const String colApprovalRequests = 'approval_requests';
  static const String colBuildingsFlats = 'buildings_flats';
  static const String colAnnouncements = 'announcements';
  static const String colDocuments = 'documents';
  static const String colEventsMeetings = 'events_meetings';
  static const String colTransactions = 'transactions';
  static const String colMaintenanceDues = 'maintenance_dues';
  static const String colElectricityBills = 'electricity_bills';
  static const String colComplaints = 'complaints';
  static const String colCommunityMessages = 'community_messages';
  static const String colNotifications = 'notifications';
  static const String colParkingSlots = 'parking_slots';
  static const String colPropertyListings = 'property_listings';
  static const String colRentalTenants = 'rental_tenants';
  static const String colStaff = 'society_staff';
  static const String colDomesticWorkers = 'domestic_workers';
  static const String colEmergencyContacts = 'emergency_contacts';
  static const String colSupportIssues = 'support_issues';
  static const String colVoiceMessages = 'voice_messages';

  // Firebase Storage buckets / paths
  static const String storageDocumentsPath = 'society_documents/';
  static const String storageComplaintsPath = 'complaint_attachments/';
  static const String storageWorkerIdsPath = 'worker_id_proofs/';
  static const String storageMeetingMinutesPath = 'meeting_minutes/';

  // Python FastAPI / Scikit-learn / NLTK backend configuration
  static const String _configuredApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
  static String get apiBaseUrl {
    if (_configuredApiBaseUrl.isNotEmpty) {
      return _configuredApiBaseUrl;
    }
    if (kIsWeb && Uri.base.host.isNotEmpty) {
      final host = Uri.base.host;
      final isLocalOrLan = host == 'localhost' ||
          host == '127.0.0.1' ||
          host.startsWith('192.168.') ||
          host.startsWith('10.');
      if (!isLocalOrLan && Uri.base.port != 8085) {
        return Uri.base.origin;
      }
      final scheme = Uri.base.scheme == 'https' ? 'https' : 'http';
      return '$scheme://$host:8000';
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
  static String get aiBaseUrlPlaceholder => apiBaseUrl;
  static const String apiAuthRegisterSociety = '/api/v1/auth/register-society';
  static const String apiAuthRegisterResident = '/api/v1/auth/register-resident';
  static const String apiAuthResidentCodeLogin = '/api/v1/auth/resident-code-login';
  static const String apiAuthRegisterCommittee = '/api/v1/auth/register-committee';
  static const String apiAuthSessionSync = '/api/v1/auth/session-sync';
  static const String apiAnnouncements = '/api/v1/announcements';
  static const String apiComplaints = '/api/v1/complaints';
  static const String apiBillingMaintenance = '/api/v1/billing/maintenance';
  static const String apiBillingElectricity = '/api/v1/billing/electricity';
  static const String apiBillingTransactions = '/api/v1/billing/transactions';
  static const String apiChatMessages = '/api/v1/chat/messages';
  static const String apiEvents = '/api/v1/events';
  static const String apiDocuments = '/api/v1/documents';
  static const String apiNotifications = '/api/v1/notifications';
  static const String apiSupportIssues = '/api/v1/support/issues';
  static const String apiSupportVoiceMessages = '/api/v1/support/voice-messages';
  static const String apiAnalyticsSummary = '/api/v1/analytics/summary';
  static const String aiChatbotEndpoint = '/api/v1/ai/chat';
  static const String aiDocSearchEndpoint = '/api/v1/ai/documents/search';
  static const String aiComplaintClassifierEndpoint = '/api/v1/ml/complaints/classify';
}

enum UserRole {
  resident('Resident'),
  committee('Committee Member');

  final String label;
  const UserRole(this.label);
}

enum ApprovalStatus {
  pending('Pending Approval'),
  approved('Approved'),
  rejected('Rejected');

  final String label;
  const ApprovalStatus(this.label);
}

enum OwnershipStatus {
  owner('Owner'),
  tenant('Tenant');

  final String label;
  const OwnershipStatus(this.label);
}

enum CommitteePosition {
  chairman('Chairman'),
  viceChairman('Vice Chairman'),
  secretary('Secretary'),
  treasurer('Treasurer'),
  member('Committee Member');

  final String label;
  const CommitteePosition(this.label);
}

enum DocumentType {
  mom('MOM'),
  agm('AGM'),
  eventLetter('Event Letter'),
  circular('Circular');

  final String label;
  const DocumentType(this.label);
}

enum ComplaintPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  final String label;
  const ComplaintPriority(this.label);
}

enum ComplaintStatus {
  pending('Pending'),
  inProgress('In Progress'),
  resolved('Resolved');

  final String label;
  const ComplaintStatus(this.label);
}

enum ComplaintCategory {
  plumbing('Plumbing'),
  electrical('Electrical'),
  security('Security'),
  housekeeping('Housekeeping'),
  parking('Parking'),
  lift('Lift & Common Area'),
  noise('Noise & Rules');

  final String label;
  const ComplaintCategory(this.label);
}

enum TransactionType {
  income('Income'),
  expense('Expense');

  final String label;
  const TransactionType(this.label);
}

enum ParkingStatus {
  occupied('Occupied'),
  vacant('Vacant'),
  visitor('Visitor');

  final String label;
  const ParkingStatus(this.label);
}

enum VehicleType {
  fourWheeler('4-Wheeler'),
  twoWheeler('2-Wheeler'),
  ev('EV');

  final String label;
  const VehicleType(this.label);
}

enum ListingType {
  sale('For Sale'),
  rent('For Rent');

  final String label;
  const ListingType(this.label);
}

enum StaffRole {
  securityGuard('Security Guard'),
  supervisor('Security Supervisor'),
  housekeeping('Housekeeping'),
  electrician('Electrician'),
  plumber('Plumber'),
  gardener('Gardener');

  final String label;
  const StaffRole(this.label);
}
