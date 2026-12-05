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

  // Future Firebase Firestore collection names
  static const String colUsers = 'users';
  static const String colAnnouncements = 'announcements';
  static const String colDocuments = 'documents';
  static const String colTransactions = 'transactions';
  static const String colMaintenanceDues = 'maintenance_dues';
  static const String colComplaints = 'complaints';
  static const String colParkingSlots = 'parking_slots';
  static const String colPropertyListings = 'property_listings';
  static const String colStaff = 'society_staff';
  static const String colDomesticWorkers = 'domestic_workers';
  static const String colEmergencyContacts = 'emergency_contacts';

  // Future Firebase Storage buckets / paths
  static const String storageDocumentsPath = 'society_documents/';
  static const String storageComplaintsPath = 'complaint_attachments/';
  static const String storageWorkerIdsPath = 'worker_id_proofs/';

  // Future Python / Scikit-learn / NLTK AI API endpoints
  static const String aiBaseUrlPlaceholder = 'https://api.societyai.local/v1';
  static const String aiChatbotEndpoint = '/ai/chat';
  static const String aiDocSearchEndpoint = '/ai/documents/search';
  static const String aiComplaintClassifierEndpoint = '/ml/complaints/classify';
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
