import 'package:material_ui/material_ui.dart' show ChangeNotifier, ThemeMode;

import '../core/constants/app_constants.dart';
import '../core/localization/app_strings.dart';
import '../data/dummy_data.dart';
import '../models/account_model.dart';
import '../models/announcement_model.dart';
import '../models/chat_message_model.dart';
import '../models/complaint_model.dart';
import '../models/document_model.dart';
import '../models/domestic_worker_model.dart';
import '../models/emergency_contact_model.dart';
import '../models/parking_model.dart';
import '../models/property_listing_model.dart';
import '../models/staff_model.dart';
import '../models/user_model.dart';
import 'ai_service.dart';

/// Central reactive application state for the frontend-only build.
///
/// Designed as a clean facade over data collections so future Firebase
/// (Auth, Firestore, Storage, FCM) and Python AI/ML repositories can plug in
/// without rewriting UI screens.
class SocietyState extends ChangeNotifier {
  UserModel? _currentUser;
  AppLanguage _selectedLanguage = AppLanguage.english;
  ThemeMode _themeMode = ThemeMode.light;

  late List<AnnouncementModel> _announcements;
  late List<SocietyDocumentModel> _documents;
  late List<AccountTransactionModel> _transactions;
  late List<MaintenanceDueModel> _maintenanceDues;
  late List<ComplaintModel> _complaints;
  late List<ParkingSlotModel> _parkingSlots;
  late List<PropertyListingModel> _propertyListings;
  late List<StaffMemberModel> _staff;
  late List<DomesticWorkerModel> _domesticWorkers;
  late List<EmergencyContactModel> _emergencyContacts;
  late List<ChatMessageModel> _chatMessages;

  SocietyState() {
    _loadInitialDummyData();
  }

  void _loadInitialDummyData() {
    _announcements = DummyData.initialAnnouncements();
    _documents = DummyData.initialDocuments();
    _transactions = DummyData.initialTransactions();
    _maintenanceDues = DummyData.initialMaintenanceDues();
    _complaints = DummyData.initialComplaints();
    _parkingSlots = DummyData.initialParkingSlots();
    _propertyListings = DummyData.initialPropertyListings();
    _staff = DummyData.initialStaff();
    _domesticWorkers = DummyData.initialDomesticWorkers();
    _emergencyContacts = DummyData.initialEmergencyContacts();
    _chatMessages = DummyData.initialAiChat();
  }

  // Getters
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isCommittee => _currentUser?.role == UserRole.committee;
  AppLanguage get selectedLanguage => _selectedLanguage;
  AppStrings get strings => AppStrings(_selectedLanguage);
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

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
    if (_chatMessages.length == 1 && !_chatMessages.first.isUser) {
      _chatMessages = [
        ChatMessageModel(
          id: _chatMessages.first.id,
          text: '${strings.hello}! ${strings.tr('ask_ai_sub')}',
          isUser: false,
          timestamp: _chatMessages.first.timestamp,
        ),
      ];
    }
    notifyListeners();
  }

  List<AnnouncementModel> get announcements => List.unmodifiable(_announcements);
  List<SocietyDocumentModel> get documents => List.unmodifiable(_documents);
  List<AccountTransactionModel> get transactions => List.unmodifiable(_transactions);
  List<MaintenanceDueModel> get maintenanceDues => List.unmodifiable(_maintenanceDues);
  List<ComplaintModel> get complaints => List.unmodifiable(_complaints);
  List<ParkingSlotModel> get parkingSlots => List.unmodifiable(_parkingSlots);
  List<PropertyListingModel> get propertyListings => List.unmodifiable(_propertyListings);
  List<StaffMemberModel> get staff => List.unmodifiable(_staff);
  List<DomesticWorkerModel> get domesticWorkers => List.unmodifiable(_domesticWorkers);
  List<EmergencyContactModel> get emergencyContacts => List.unmodifiable(_emergencyContacts);
  List<ChatMessageModel> get chatMessages => List.unmodifiable(_chatMessages);

  int get totalFlats => DummyData.totalFlats;
  int get totalResidents => DummyData.totalResidents;

  // Computed metrics
  double get totalIncome => _transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (sum, t) => sum + t.amount);

  double get societyBalance => 2450000 + totalIncome - totalExpense;

  List<MaintenanceDueModel> get currentResidentDues {
    final flat = _currentUser?.flatNumber ?? 'A-402';
    return _maintenanceDues.where((d) => d.flatNumber == flat).toList();
  }

  double get currentResidentPendingAmount => currentResidentDues
      .where((d) => !d.isPaid)
      .fold(0, (sum, d) => sum + d.amount);

  int get openComplaintsCount =>
      _complaints.where((c) => c.status != ComplaintStatus.resolved).length;

  int get highPriorityOpenCount => _complaints
      .where((c) =>
          c.status != ComplaintStatus.resolved &&
          c.priority == ComplaintPriority.high)
      .length;

  int get resolvedComplaintsCount =>
      _complaints.where((c) => c.status == ComplaintStatus.resolved).length;

  // -------------------- AUTHENTICATION --------------------

  void login({
    required String email,
    required UserRole role,
    String? customName,
    String? customFlat,
  }) {
    final template =
        role == UserRole.committee ? DummyData.demoCommittee : DummyData.demoResident;
    _currentUser = template.copyWith(
      email: email.trim(),
      name: (customName != null && customName.trim().isNotEmpty)
          ? customName.trim()
          : template.name,
      flatNumber: (customFlat != null && customFlat.trim().isNotEmpty)
          ? customFlat.trim().toUpperCase()
          : template.flatNumber,
      role: role,
    );
    notifyListeners();
  }

  void register({
    required String name,
    required String email,
    required String phone,
    required String flatNumber,
    required String wing,
    required UserRole role,
  }) {
    _currentUser = UserModel(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      flatNumber: flatNumber.trim().toUpperCase(),
      wing: wing.trim(),
      role: role,
      designation: role == UserRole.committee ? 'Committee Member' : null,
    );
    notifyListeners();
  }

  void switchRolePreview(UserRole role) {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      role: role,
      designation: role == UserRole.committee ? 'Secretary' : null,
    );
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  // -------------------- ANNOUNCEMENTS --------------------

  void addAnnouncement({
    required String title,
    required String message,
    required String category,
    required String audience,
    bool isPinned = false,
  }) {
    final item = AnnouncementModel(
      id: 'ann_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      message: message.trim(),
      category: category,
      authorName: _currentUser?.name ?? 'Committee Member',
      createdAt: DateTime.now(),
      isPinned: isPinned,
      audience: audience,
    );
    _announcements = [item, ..._announcements];
    notifyListeners();
  }

  void updateAnnouncement(AnnouncementModel updated) {
    _announcements = _announcements
        .map((a) => a.id == updated.id ? updated : a)
        .toList();
    notifyListeners();
  }

  void deleteAnnouncement(String id) {
    _announcements = _announcements.where((a) => a.id != id).toList();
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
    final doc = SocietyDocumentModel(
      id: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      type: type,
      summary: summary.trim(),
      content: content.trim(),
      fileName: fileName.trim().isEmpty ? 'document.pdf' : fileName.trim(),
      fileSize: '1.2 MB',
      uploadedBy: _currentUser?.name ?? 'Committee Member',
      uploadedAt: DateTime.now(),
      tags: tags,
    );
    _documents = [doc, ..._documents];
    notifyListeners();
  }

  void deleteDocument(String id) {
    _documents = _documents.where((d) => d.id != id).toList();
    notifyListeners();
  }

  // -------------------- ACCOUNTS & MAINTENANCE DUES --------------------

  void payMaintenanceDue(String dueId) {
    _maintenanceDues = _maintenanceDues.map((d) {
      if (d.id != dueId) return d;
      return d.copyWith(
        isPaid: true,
        paidOn: DateTime.now(),
        receiptNo: 'RCPT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      );
    }).toList();

    final paidDue = _maintenanceDues.firstWhere((d) => d.id == dueId);
    _transactions = [
      AccountTransactionModel(
        id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Maintenance Paid - ${paidDue.flatNumber}',
        description: '${paidDue.billingMonth} by ${paidDue.residentName}',
        category: 'Maintenance',
        amount: paidDue.amount,
        type: TransactionType.income,
        date: DateTime.now(),
        referenceNo: paidDue.receiptNo,
      ),
      ..._transactions,
    ];
    notifyListeners();
  }

  void toggleDueStatus(String dueId) {
    _maintenanceDues = _maintenanceDues.map((d) {
      if (d.id != dueId) return d;
      return d.copyWith(
        isPaid: !d.isPaid,
        paidOn: !d.isPaid ? DateTime.now() : null,
        receiptNo: !d.isPaid
            ? 'RCPT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}'
            : null,
      );
    }).toList();
    notifyListeners();
  }

  void addTransaction({
    required String title,
    required String description,
    required String category,
    required double amount,
    required TransactionType type,
  }) {
    final tx = AccountTransactionModel(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      description: description.trim(),
      category: category,
      amount: amount,
      type: type,
      date: DateTime.now(),
      referenceNo: 'REF-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
    );
    _transactions = [tx, ..._transactions];
    notifyListeners();
  }

  // -------------------- COMPLAINTS --------------------

  void addComplaint({
    required String title,
    required String description,
    required ComplaintCategory category,
    required ComplaintPriority priority,
  }) {
    final nextNum = 1043 + _complaints.length;
    final now = DateTime.now();
    final complaint = ComplaintModel(
      id: 'CMP-$nextNum',
      title: title.trim(),
      description: description.trim(),
      category: category,
      priority: priority,
      status: ComplaintStatus.pending,
      flatNumber: _currentUser?.flatNumber ?? 'A-402',
      residentName: _currentUser?.name ?? 'Resident',
      createdAt: now,
      updatedAt: now,
    );
    _complaints = [complaint, ..._complaints];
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
    _complaints = _complaints.map((c) {
      if (c.id != id) return c;
      return c.copyWith(
        status: status ?? c.status,
        priority: priority ?? c.priority,
        category: category ?? c.category,
        assignedTo: assignedTo ?? c.assignedTo,
        committeeRemark: committeeRemark ?? c.committeeRemark,
        updatedAt: DateTime.now(),
      );
    }).toList();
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
    _parkingSlots = _parkingSlots.map((slot) {
      if (slot.id != slotId) return slot;
      if (status != ParkingStatus.occupied) {
        return slot.copyWith(status: status, clearAllocation: true);
      }
      return slot.copyWith(
        status: ParkingStatus.occupied,
        allocatedFlat: flatNumber?.trim().toUpperCase(),
        ownerName: ownerName?.trim(),
        vehicleNumber: vehicleNumber?.trim().toUpperCase(),
        vehicleModel: vehicleModel?.trim(),
      );
    }).toList();
    notifyListeners();
  }

  void addParkingSlot({
    required String slotCode,
    required String level,
    required VehicleType vehicleType,
  }) {
    final slot = ParkingSlotModel(
      id: 'pk_${DateTime.now().millisecondsSinceEpoch}',
      slotCode: slotCode.trim().toUpperCase(),
      level: level.trim(),
      vehicleType: vehicleType,
      status: ParkingStatus.vacant,
    );
    _parkingSlots = [..._parkingSlots, slot];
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
    final listing = PropertyListingModel(
      id: 'prop_${DateTime.now().millisecondsSinceEpoch}',
      flatNumber: flatNumber.trim().toUpperCase(),
      wing: wing.trim(),
      title: title.trim(),
      type: type,
      bhk: bhk,
      areaSqFt: areaSqFt,
      priceDisplay: priceDisplay.trim(),
      furnishing: furnishing,
      ownerName: _currentUser?.name ?? 'Society Member',
      contactPhone: _currentUser?.phone ?? '+91 98200 00000',
      description: description.trim(),
      isApproved: isCommittee,
      isAvailable: true,
      postedAt: DateTime.now(),
    );
    _propertyListings = [listing, ..._propertyListings];
    notifyListeners();
  }

  void togglePropertyApproval(String id) {
    _propertyListings = _propertyListings
        .map((p) => p.id == id ? p.copyWith(isApproved: !p.isApproved) : p)
        .toList();
    notifyListeners();
  }

  void togglePropertyAvailability(String id) {
    _propertyListings = _propertyListings
        .map((p) => p.id == id ? p.copyWith(isAvailable: !p.isAvailable) : p)
        .toList();
    notifyListeners();
  }

  void deletePropertyListing(String id) {
    _propertyListings = _propertyListings.where((p) => p.id != id).toList();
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
    final member = StaffMemberModel(
      id: 'stf_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      role: role,
      shift: shift.trim(),
      gateOrZone: gateOrZone.trim(),
      phone: phone.trim(),
      isOnDuty: true,
      employeeCode: 'STF-${100 + _staff.length}',
      joinedDate: DateTime.now(),
    );
    _staff = [member, ..._staff];
    notifyListeners();
  }

  void toggleStaffDuty(String id) {
    _staff = _staff
        .map((s) => s.id == id ? s.copyWith(isOnDuty: !s.isOnDuty) : s)
        .toList();
    notifyListeners();
  }

  void removeStaffMember(String id) {
    _staff = _staff.where((s) => s.id != id).toList();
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
    final worker = DomesticWorkerModel(
      id: 'dw_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      serviceType: serviceType,
      phone: phone.trim(),
      assignedFlats: flats ?? [_currentUser?.flatNumber ?? 'A-402'],
      passId: 'PASS-DW-${140 + _domesticWorkers.length}',
      shiftTiming: shiftTiming.trim(),
      isVerified: isCommittee,
      isInsidePremises: false,
      idProofType: idProofType,
      logs: const [],
    );
    _domesticWorkers = [worker, ..._domesticWorkers];
    notifyListeners();
  }

  void toggleWorkerVerification(String id) {
    _domesticWorkers = _domesticWorkers
        .map((w) => w.id == id ? w.copyWith(isVerified: !w.isVerified) : w)
        .toList();
    notifyListeners();
  }

  void toggleWorkerCheckInOut(String id) {
    _domesticWorkers = _domesticWorkers.map((w) {
      if (w.id != id) return w;
      final entering = !w.isInsidePremises;
      final newLog = WorkerAttendanceLog(
        timestampLabel: 'Just now',
        gate: 'Main Gate',
        isEntry: entering,
      );
      return w.copyWith(
        isInsidePremises: entering,
        logs: [newLog, ...w.logs],
      );
    }).toList();
    notifyListeners();
  }

  void removeDomesticWorker(String id) {
    _domesticWorkers = _domesticWorkers.where((w) => w.id != id).toList();
    notifyListeners();
  }

  // -------------------- AI ASSISTANT CHAT --------------------

  void sendAiChatMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final userMsg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}_u',
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    final reply = AiService.generateAssistantReply(
      trimmed,
      language: _selectedLanguage,
      residentName: _currentUser?.name.split(' ').first ?? 'Resident',
      flatNumber: _currentUser?.flatNumber ?? 'A-402',
      pendingMaintenanceTotal: currentResidentPendingAmount,
      openComplaintsCount: openComplaintsCount,
      complaints: _complaints,
    );

    final botMsg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}_b',
      text: reply.text,
      isUser: false,
      timestamp: DateTime.now(),
      suggestedActionLabel: reply.suggestedActionLabel,
      suggestedRouteKey: reply.suggestedRouteKey,
    );

    _chatMessages = [..._chatMessages, userMsg, botMsg];
    notifyListeners();
  }

  void clearAiChat() {
    _chatMessages = DummyData.initialAiChat();
    notifyListeners();
  }

  // -------------------- ANALYTICS HELPERS --------------------

  Map<ComplaintCategory, int> get complaintCountByCategory {
    final map = <ComplaintCategory, int>{
      for (final c in ComplaintCategory.values) c: 0,
    };
    for (final c in _complaints) {
      map[c.category] = (map[c.category] ?? 0) + 1;
    }
    return map;
  }

  Map<ComplaintPriority, int> get complaintCountByPriority {
    final map = <ComplaintPriority, int>{
      for (final p in ComplaintPriority.values) p: 0,
    };
    for (final c in _complaints) {
      map[c.priority] = (map[c.priority] ?? 0) + 1;
    }
    return map;
  }
}
