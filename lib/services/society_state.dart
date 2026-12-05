import 'package:material_ui/material_ui.dart' show ChangeNotifier, ThemeMode;

import '../core/constants/app_constants.dart';
import '../core/localization/app_strings.dart';
import '../models/account_model.dart';
import '../models/announcement_model.dart';
import '../models/chat_message_model.dart';
import '../models/complaint_model.dart';
import '../models/document_model.dart';
import '../models/domestic_worker_model.dart';
import '../models/emergency_contact_model.dart';
import '../models/parking_model.dart';
import '../models/property_listing_model.dart';
import '../models/society_model.dart';
import '../models/staff_model.dart';
import '../models/user_model.dart';
import 'society_backend.dart';

/// Central reactive application state wired to [SocietyBackend].
///
/// Enforces role-based authorization and strict society-level data isolation
/// across multiple societies.
class SocietyState extends ChangeNotifier {
  final SocietyBackend _backend;
  UserModel? _currentUser;
  AppLanguage _selectedLanguage = AppLanguage.english;
  ThemeMode _themeMode = ThemeMode.light;
  bool _rememberMe = false;
  String? _rememberedIdentifier;

  SocietyState({SocietyBackend? backend})
      : _backend = backend ?? SocietyBackend();

  SocietyBackend get backend => _backend;

  String? get _actorId => _currentUser?.id;

  // -------------------- SESSION & ROLE GETTERS --------------------

  UserModel? get currentUser => _currentUser;
  SocietyModel? get currentSociety => _backend.getSocietyForActor(_actorId);
  AppLanguage get selectedLanguage => _selectedLanguage;
  AppStrings get strings => AppStrings(_selectedLanguage);
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get rememberMe => _rememberMe;
  String? get rememberedIdentifier => _rememberedIdentifier;

  void toggleDarkMode() {
    _themeMode = isDarkMode ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setDarkMode(bool enabled) {
    final next = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == next) return;
    _themeMode = next;
    notifyListeners();
  }

  void setLanguage(AppLanguage language) {
    if (_selectedLanguage == language) return;
    _selectedLanguage = language;
    _backend.updateInitialChatGreeting(
      _actorId,
      '${strings.hello}! ${strings.tr('ask_ai_sub')}',
    );
    notifyListeners();
  }

  bool get isAuthenticated =>
      _currentUser != null && _currentUser!.isApproved;

  bool get isCommittee =>
      isAuthenticated && _currentUser!.role == UserRole.committee;

  bool get isApprovedResident =>
      isAuthenticated && _currentUser!.role == UserRole.resident;

  bool get canVerifyResidents =>
      isCommittee && (_currentUser?.canVerifyResidents ?? false);

  bool get canManageCommittee =>
      isCommittee && (_currentUser?.canManageCommittee ?? false);

  // -------------------- SOCIETY-ISOLATED COLLECTIONS --------------------

  List<AnnouncementModel> get announcements =>
      _backend.getAnnouncements(_actorId);

  List<SocietyDocumentModel> get documents => _backend.getDocuments(_actorId);

  List<AccountTransactionModel> get transactions =>
      _backend.getTransactions(_actorId);

  List<MaintenanceDueModel> get maintenanceDues =>
      _backend.getMaintenanceDues(_actorId);

  List<ComplaintModel> get complaints => _backend.getComplaints(_actorId);

  List<ParkingSlotModel> get parkingSlots => _backend.getParkingSlots(_actorId);

  List<PropertyListingModel> get propertyListings =>
      _backend.getPropertyListings(_actorId);

  List<StaffMemberModel> get staff => _backend.getStaff(_actorId);

  List<DomesticWorkerModel> get domesticWorkers =>
      _backend.getDomesticWorkers(_actorId);

  List<EmergencyContactModel> get emergencyContacts =>
      _backend.getEmergencyContacts(_actorId);

  List<ChatMessageModel> get chatMessages => _backend.getChatMessages(_actorId);

  int get totalFlats => _backend.getTotalFlats(_actorId);
  int get totalResidents => _backend.getTotalResidents(_actorId);

  // -------------------- COMPUTED METRICS --------------------

  double get totalIncome => transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (sum, t) => sum + t.amount);

  double get totalExpense => transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (sum, t) => sum + t.amount);

  double get societyBalance =>
      _backend.getOpeningBalance(_actorId) + totalIncome - totalExpense;

  List<MaintenanceDueModel> get currentResidentDues {
    final flat = _currentUser?.flatNumber;
    if (flat == null) return const [];
    return maintenanceDues.where((d) => d.flatNumber == flat).toList();
  }

  double get currentResidentPendingAmount => currentResidentDues
      .where((d) => !d.isPaid)
      .fold(0, (sum, d) => sum + d.amount);

  int get openComplaintsCount =>
      complaints.where((c) => c.status != ComplaintStatus.resolved).length;

  int get highPriorityOpenCount => complaints
      .where((c) =>
          c.status != ComplaintStatus.resolved &&
          c.priority == ComplaintPriority.high)
      .length;

  int get resolvedComplaintsCount =>
      complaints.where((c) => c.status == ComplaintStatus.resolved).length;

  // -------------------- AUTHENTICATION & REGISTRATION --------------------

  SocietyModel? findSocietyById(String societyId) =>
      _backend.findSocietyById(societyId);

  SocietyModel verifySocietyAndInviteCode({
    required String societyId,
    required String inviteCode,
  }) =>
      _backend.verifySocietyAndInviteCode(
        societyId: societyId,
        inviteCode: inviteCode,
      );

  AuthOutcome loginWithCredentials({
    required String identifier,
    required String password,
    bool rememberMe = false,
  }) {
    final outcome = _backend.authenticate(
      identifier: identifier,
      password: password,
    );
    _rememberMe = rememberMe;
    if (outcome.isAuthenticated) {
      _currentUser = outcome.user;
      _rememberedIdentifier = rememberMe ? identifier.trim() : null;
      notifyListeners();
    } else {
      _currentUser = null;
      notifyListeners();
    }
    return outcome;
  }

  ({SocietyModel society, UserModel admin}) registerSociety({
    required String societyName,
    String? address,
    int? buildingCount,
    required String adminName,
    required String adminEmail,
    required String adminPhone,
    String? designation,
    String? flatNumber,
    String? wing,
    required String password,
  }) {
    final result = _backend.registerSociety(
      societyName: societyName,
      address: address,
      buildingCount: buildingCount,
      adminName: adminName,
      adminEmail: adminEmail,
      adminPhone: adminPhone,
      designation: designation,
      flatNumber: flatNumber,
      wing: wing,
      password: password,
    );
    _currentUser = result.admin;
    notifyListeners();
    return result;
  }

  ({UserModel user, SocietyModel society}) registerResident({
    required String name,
    required String email,
    required String phone,
    required String societyId,
    String? wing,
    required String flatNumber,
    OwnershipStatus ownershipStatus = OwnershipStatus.owner,
    required String password,
  }) {
    final result = _backend.registerResident(
      name: name,
      email: email,
      phone: phone,
      societyId: societyId,
      wing: wing,
      flatNumber: flatNumber,
      ownershipStatus: ownershipStatus,
      password: password,
    );
    // Newly registered residents remain Pending Approval and are not signed into the dashboard.
    _currentUser = null;
    notifyListeners();
    return result;
  }

  ({UserModel user, SocietyModel society}) registerCommitteeApplicant({
    required String societyId,
    required String inviteCode,
    required String name,
    required String email,
    required String phone,
    required String flatNumber,
    String? wing,
    required CommitteePosition requestedPosition,
    required String password,
  }) {
    final result = _backend.registerCommitteeApplicant(
      societyId: societyId,
      inviteCode: inviteCode,
      name: name,
      email: email,
      phone: phone,
      flatNumber: flatNumber,
      wing: wing,
      requestedPosition: requestedPosition,
      password: password,
    );
    _currentUser = null;
    notifyListeners();
    return result;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  // -------------------- RESIDENT VERIFICATION & COMMITTEE ACCESS --------------------

  List<UserModel> get societyResidents =>
      isCommittee ? _backend.getResidentsForSociety(_actorId) : const [];

  int get pendingResidentsCount =>
      isCommittee ? _backend.getPendingResidentsCount(_actorId) : 0;

  List<UserModel> get societyCommitteeMembers =>
      isCommittee ? _backend.getCommitteeMembersForSociety(_actorId) : const [];

  List<UserModel> get societyCommitteeApplicants => isCommittee
      ? _backend.getCommitteeApplicantsForSociety(_actorId)
      : const [];

  int get pendingCommitteeCount =>
      isCommittee ? _backend.getPendingCommitteeCount(_actorId) : 0;

  UserModel reviewCommitteeApplicant({
    required String userId,
    required bool approve,
    String? assignedDesignation,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) {
    final updated = _backend.reviewCommitteeApplicant(
      actorUserId: _actorId,
      targetUserId: userId,
      approve: approve,
      assignedDesignation: assignedDesignation,
      canVerifyResidents: canVerifyResidents,
      canManageCommittee: canManageCommittee,
    );
    notifyListeners();
    return updated;
  }

  String regenerateCommitteeInviteCode() {
    final code = _backend.regenerateCommitteeInviteCode(_actorId);
    notifyListeners();
    return code;
  }

  UserModel reviewResidentRegistration({
    required String userId,
    required bool approve,
  }) {
    final updated = _backend.reviewResident(
      actorUserId: _actorId,
      targetUserId: userId,
      approve: approve,
    );
    notifyListeners();
    return updated;
  }

  UserModel addCommitteeMember({
    required String name,
    required String email,
    required String phone,
    required String designation,
    String? flatNumber,
    String? wing,
    required String password,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) {
    final member = _backend.addCommitteeMember(
      actorUserId: _actorId,
      name: name,
      email: email,
      phone: phone,
      designation: designation,
      flatNumber: flatNumber,
      wing: wing,
      password: password,
      canVerifyResidents: canVerifyResidents,
      canManageCommittee: canManageCommittee,
    );
    notifyListeners();
    return member;
  }

  UserModel promoteResidentToCommittee({
    required String residentId,
    required String designation,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) {
    final promoted = _backend.promoteResidentToCommittee(
      actorUserId: _actorId,
      residentId: residentId,
      designation: designation,
      canVerifyResidents: canVerifyResidents,
      canManageCommittee: canManageCommittee,
    );
    notifyListeners();
    return promoted;
  }

  UserModel updateCommitteePermissions({
    required String memberId,
    required bool canVerifyResidents,
    required bool canManageCommittee,
  }) {
    final updated = _backend.updateCommitteePermissions(
      actorUserId: _actorId,
      memberId: memberId,
      canVerifyResidents: canVerifyResidents,
      canManageCommittee: canManageCommittee,
    );
    _currentUser = _backend.refreshUser(_actorId);
    notifyListeners();
    return updated;
  }

  // -------------------- ANNOUNCEMENTS --------------------

  void addAnnouncement({
    required String title,
    required String message,
    required String category,
    required String audience,
    bool isPinned = false,
  }) {
    _backend.addAnnouncement(
      _actorId,
      title: title,
      message: message,
      category: category,
      audience: audience,
      isPinned: isPinned,
    );
    notifyListeners();
  }

  void updateAnnouncement(AnnouncementModel updated) {
    _backend.updateAnnouncement(_actorId, updated);
    notifyListeners();
  }

  void deleteAnnouncement(String id) {
    _backend.deleteAnnouncement(_actorId, id);
    notifyListeners();
  }

  // -------------------- DOCUMENTS (MOM, AGM, EVENT LETTERS) --------------------

  void addDocument({
    required String title,
    required DocumentType type,
    required String summary,
    required String content,
    required String fileName,
    required List<String> tags,
  }) {
    _backend.addDocument(
      _actorId,
      title: title,
      type: type,
      summary: summary,
      content: content,
      fileName: fileName,
      tags: tags,
    );
    notifyListeners();
  }

  void deleteDocument(String id) {
    _backend.deleteDocument(_actorId, id);
    notifyListeners();
  }

  // -------------------- ACCOUNTS & MAINTENANCE DUES --------------------

  void payMaintenanceDue(String dueId) {
    _backend.payMaintenanceDue(_actorId, dueId);
    notifyListeners();
  }

  void toggleDueStatus(String dueId) {
    _backend.toggleDueStatus(_actorId, dueId);
    notifyListeners();
  }

  void addTransaction({
    required String title,
    required String description,
    required String category,
    required double amount,
    required TransactionType type,
  }) {
    _backend.addTransaction(
      _actorId,
      title: title,
      description: description,
      category: category,
      amount: amount,
      type: type,
    );
    notifyListeners();
  }

  // -------------------- COMPLAINTS --------------------

  void addComplaint({
    required String title,
    required String description,
    required ComplaintCategory category,
    required ComplaintPriority priority,
  }) {
    _backend.addComplaint(
      _actorId,
      title: title,
      description: description,
      category: category,
      priority: priority,
    );
    notifyListeners();
  }

  void updateComplaint({
    required String id,
    ComplaintStatus? status,
    ComplaintPriority? priority,
    ComplaintCategory? category,
    String? assignedTo,
    String? committeeRemark,
  }) {
    _backend.updateComplaint(
      _actorId,
      id: id,
      status: status,
      priority: priority,
      category: category,
      assignedTo: assignedTo,
      committeeRemark: committeeRemark,
    );
    notifyListeners();
  }

  // -------------------- PARKING --------------------

  void allocateParkingSlot({
    required String slotId,
    required ParkingStatus status,
    String? flatNumber,
    String? ownerName,
    String? vehicleNumber,
    String? vehicleModel,
  }) {
    _backend.allocateParkingSlot(
      _actorId,
      slotId: slotId,
      status: status,
      flatNumber: flatNumber,
      ownerName: ownerName,
      vehicleNumber: vehicleNumber,
      vehicleModel: vehicleModel,
    );
    notifyListeners();
  }

  void addParkingSlot({
    required String slotCode,
    required String level,
    required VehicleType vehicleType,
  }) {
    _backend.addParkingSlot(
      _actorId,
      slotCode: slotCode,
      level: level,
      vehicleType: vehicleType,
    );
    notifyListeners();
  }

  // -------------------- FLAT SELLING & RENTAL --------------------

  void addPropertyListing({
    required String flatNumber,
    required String wing,
    required String title,
    required ListingType type,
    required String bhk,
    required int areaSqFt,
    required String priceDisplay,
    required String furnishing,
    required String description,
  }) {
    _backend.addPropertyListing(
      _actorId,
      flatNumber: flatNumber,
      wing: wing,
      title: title,
      type: type,
      bhk: bhk,
      areaSqFt: areaSqFt,
      priceDisplay: priceDisplay,
      furnishing: furnishing,
      description: description,
    );
    notifyListeners();
  }

  void togglePropertyApproval(String id) {
    _backend.togglePropertyApproval(_actorId, id);
    notifyListeners();
  }

  void togglePropertyAvailability(String id) {
    _backend.togglePropertyAvailability(_actorId, id);
    notifyListeners();
  }

  void deletePropertyListing(String id) {
    _backend.deletePropertyListing(_actorId, id);
    notifyListeners();
  }

  // -------------------- SECURITY GUARD & STAFF --------------------

  void addStaffMember({
    required String name,
    required StaffRole role,
    required String shift,
    required String gateOrZone,
    required String phone,
  }) {
    _backend.addStaffMember(
      _actorId,
      name: name,
      role: role,
      shift: shift,
      gateOrZone: gateOrZone,
      phone: phone,
    );
    notifyListeners();
  }

  void toggleStaffDuty(String id) {
    _backend.toggleStaffDuty(_actorId, id);
    notifyListeners();
  }

  void removeStaffMember(String id) {
    _backend.removeStaffMember(_actorId, id);
    notifyListeners();
  }

  // -------------------- DOMESTIC WORKERS --------------------

  void registerDomesticWorker({
    required String name,
    required String serviceType,
    required String phone,
    required String shiftTiming,
    required String idProofType,
    List<String>? flats,
  }) {
    _backend.registerDomesticWorker(
      _actorId,
      name: name,
      serviceType: serviceType,
      phone: phone,
      shiftTiming: shiftTiming,
      idProofType: idProofType,
      flats: flats,
    );
    notifyListeners();
  }

  void toggleWorkerVerification(String id) {
    _backend.toggleWorkerVerification(_actorId, id);
    notifyListeners();
  }

  void toggleWorkerCheckInOut(String id) {
    _backend.toggleWorkerCheckInOut(_actorId, id);
    notifyListeners();
  }

  void removeDomesticWorker(String id) {
    _backend.removeDomesticWorker(_actorId, id);
    notifyListeners();
  }

  // -------------------- AI ASSISTANT CHAT --------------------

  void sendAiChatMessage(String text) {
    _backend.sendAiChatMessage(
      _actorId,
      text,
      language: _selectedLanguage,
      pendingMaintenanceTotal: currentResidentPendingAmount,
    );
    notifyListeners();
  }

  void clearAiChat() {
    _backend.clearAiChat(_actorId);
    notifyListeners();
  }

  // -------------------- ANALYTICS HELPERS --------------------

  Map<ComplaintCategory, int> get complaintCountByCategory {
    final map = <ComplaintCategory, int>{
      for (final c in ComplaintCategory.values) c: 0,
    };
    for (final c in complaints) {
      map[c.category] = (map[c.category] ?? 0) + 1;
    }
    return map;
  }

  Map<ComplaintPriority, int> get complaintCountByPriority {
    final map = <ComplaintPriority, int>{
      for (final p in ComplaintPriority.values) p: 0,
    };
    for (final c in complaints) {
      map[c.priority] = (map[c.priority] ?? 0) + 1;
    }
    return map;
  }
}
