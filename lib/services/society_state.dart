import 'dart:async';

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
import '../models/society_model.dart';
import '../models/staff_model.dart';
import '../models/support_model.dart';
import '../models/user_model.dart';
import 'ai_service.dart';
import 'api_client.dart';
import 'firebase_sync_service.dart';
import 'remote_mappers.dart';
import 'society_backend.dart';

/// Central reactive application state wired to [SocietyBackend], [ApiClient],
/// and [FirebaseSyncService].
///
/// Enforces role-based authorization and strict society-level data isolation
/// across multiple societies while preserving full UI compatibility.
class SocietyState extends ChangeNotifier {
  final SocietyBackend _backend;
  final ApiClient _apiClient;
  final FirebaseSyncService _firebaseSync;
  UserModel? _currentUser;
  SocietyModel? _remoteSociety;
  bool _remoteSessionActive = false;
  AppLanguage _selectedLanguage = AppLanguage.english;
  ThemeMode _themeMode = ThemeMode.light;
  bool _rememberMe = false;
  String? _rememberedIdentifier;

  List<AnnouncementModel> _remoteAnnouncements = const [];
  List<SocietyDocumentModel> _remoteDocuments = const [];
  List<AccountTransactionModel> _remoteTransactions = const [];
  List<MaintenanceDueModel> _remoteMaintenanceDues = const [];
  List<ComplaintModel> _remoteComplaints = const [];
  List<ParkingSlotModel> _remoteParkingSlots = const [];
  List<PropertyListingModel> _remotePropertyListings = const [];
  List<StaffMemberModel> _remoteStaff = const [];
  List<DomesticWorkerModel> _remoteDomesticWorkers = const [];
  List<EmergencyContactModel> _remoteEmergencyContacts = const [];
  List<SupportIssueModel> _remoteSupportIssues = const [];
  List<VoiceMessageModel> _remoteVoiceMessages = const [];
  final List<SupportIssueModel> _localSupportIssues = [];
  final List<VoiceMessageModel> _localVoiceMessages = [];
  List<UserModel> _remoteResidents = const [];
  List<UserModel> _remoteCommitteeMembers = const [];
  List<UserModel> _remoteCommitteeApplicants = const [];
  List<ChatMessageModel> _remoteAiChat = DummyData.initialAiChat();
  bool _isLoadingMembers = false;
  String? _memberSyncError;

  List<Map<String, dynamic>> _remoteElectricityBills = const [];
  List<Map<String, dynamic>> _remoteCommunityMessages = const [];
  List<Map<String, dynamic>> _remoteNotifications = const [];
  Map<String, dynamic>? _remoteAnalyticsSummary;

  SocietyState({
    SocietyBackend? backend,
    ApiClient? apiClient,
    FirebaseSyncService? firebaseSync,
  })  : _backend = backend ?? SocietyBackend(),
        _apiClient = apiClient ?? ApiClient(),
        _firebaseSync = firebaseSync ?? FirebaseSyncService();

  SocietyBackend get backend => _backend;
  ApiClient get apiClient => _apiClient;
  FirebaseSyncService get firebaseSync => _firebaseSync;
  bool get isRemoteSession => _remoteSessionActive;
  bool get isLoadingMembers => _isLoadingMembers;
  String? get memberSyncError => _memberSyncError;

  List<Map<String, dynamic>> get remoteElectricityBills =>
      List.unmodifiable(_remoteElectricityBills);
  List<Map<String, dynamic>> get remoteCommunityMessages =>
      List.unmodifiable(_remoteCommunityMessages);
  List<Map<String, dynamic>> get remoteNotifications =>
      List.unmodifiable(_remoteNotifications);
  Map<String, dynamic>? get remoteAnalyticsSummary => _remoteAnalyticsSummary;

  String? get _actorId => _currentUser?.id;

  // -------------------- SESSION & ROLE GETTERS --------------------

  UserModel? get currentUser => _currentUser;
  SocietyModel? get currentSociety => _remoteSessionActive
      ? _remoteSociety
      : _backend.getSocietyForActor(_actorId);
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

  bool get isBuildingAdmin =>
      isCommittee &&
      (_currentUser?.isSocietyAdmin ?? false) &&
      (_currentUser?.canManageCommittee ?? false) &&
      (currentSociety == null ||
          currentSociety!.buildingAdminId == _currentUser?.id);


  int get totalResidentsCount => societyResidents.length;

  int get approvedResidentsCount => societyResidents
      .where((r) => r.approvalStatus == ApprovalStatus.approved)
      .length;

  int get totalCommitteeMembersCount => societyCommitteeMembers.length;

  int get pendingCommitteeApprovalsCount =>
      societyCommitteeMembers
          .where((m) => m.approvalStatus == ApprovalStatus.pending)
          .length +
      societyCommitteeApplicants
          .where((a) => a.approvalStatus == ApprovalStatus.pending)
          .length;
  // -------------------- SOCIETY-ISOLATED COLLECTIONS --------------------

  List<AnnouncementModel> get announcements => _remoteSessionActive
      ? _remoteAnnouncements
      : _backend.getAnnouncements(_actorId);

  List<SocietyDocumentModel> get documents => _remoteSessionActive
      ? _remoteDocuments
      : _backend.getDocuments(_actorId);

  List<AccountTransactionModel> get transactions => _remoteSessionActive
      ? _remoteTransactions
      : _backend.getTransactions(_actorId);

  List<MaintenanceDueModel> get maintenanceDues => _remoteSessionActive
      ? _remoteMaintenanceDues
      : _backend.getMaintenanceDues(_actorId);

  List<ComplaintModel> get complaints => _remoteSessionActive
      ? _remoteComplaints
      : _backend.getComplaints(_actorId);

  List<ParkingSlotModel> get parkingSlots => _remoteSessionActive
      ? _remoteParkingSlots
      : _backend.getParkingSlots(_actorId);

  List<PropertyListingModel> get propertyListings => _remoteSessionActive
      ? _remotePropertyListings
      : _backend.getPropertyListings(_actorId);

  List<StaffMemberModel> get staff =>
      _remoteSessionActive ? _remoteStaff : _backend.getStaff(_actorId);

  List<DomesticWorkerModel> get domesticWorkers => _remoteSessionActive
      ? _remoteDomesticWorkers
      : _backend.getDomesticWorkers(_actorId);

  List<EmergencyContactModel> get emergencyContacts => _remoteSessionActive
      ? _remoteEmergencyContacts
      : _backend.getEmergencyContacts(_actorId);

  List<SupportIssueModel> get supportIssues => _remoteSessionActive
      ? List.unmodifiable(_remoteSupportIssues)
      : List.unmodifiable(_localSupportIssues);

  List<VoiceMessageModel> get voiceMessages => _remoteSessionActive
      ? List.unmodifiable(_remoteVoiceMessages)
      : List.unmodifiable(_localVoiceMessages);

  List<ChatMessageModel> get chatMessages => _remoteSessionActive
      ? List.unmodifiable(_remoteAiChat)
      : _backend.getChatMessages(_actorId);

  int get totalFlats => _remoteSessionActive
      ? (_remoteSociety?.buildingCount ?? 0) * 16
      : _backend.getTotalFlats(_actorId);
  int get totalResidents => _remoteSessionActive
      ? _remoteResidents.where((u) => u.isApproved).length
      : _backend.getTotalResidents(_actorId);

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

  ({SocietyModel society, UserModel admin, List<UserModel> committeeMembers})
      registerSociety({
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
    List<InitialCommitteeMemberDraft> committeeMembers = const [],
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
      committeeMembers: committeeMembers,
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
    String? residentCode,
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
      residentCode: residentCode,
      ownershipStatus: ownershipStatus,
      password: password,
    );
    // Newly registered residents remain Pending Approval and are not signed into the dashboard.
    _currentUser = null;
    notifyListeners();
    return result;
  }

  AuthOutcome loginWithResidentCode({required String residentCode}) {
    final outcome = _backend.loginWithResidentCode(residentCode: residentCode);
    if (outcome.isAuthenticated) {
      _currentUser = outcome.user;
    } else {
      _currentUser = null;
    }
    notifyListeners();
    return outcome;
  }

  Future<AuthOutcome> loginWithResidentCodeAsync({
    required String residentCode,
  }) async {
    try {
      final res = await _apiClient.residentCodeLogin(residentCode);
      final status = res['status']?.toString() ?? 'invalidCredentials';
      final user = RemoteMappers.parseUser(
          (res['user'] as Map).cast<String, dynamic>());
      final society = RemoteMappers.parseSociety(
          (res['society'] as Map).cast<String, dynamic>());
      if (status == 'pendingApproval') {
        _remoteSessionActive = false;
        _currentUser = null;
        notifyListeners();
        return AuthOutcome.pendingApproval(user, society);
      }
      if (status == 'rejected') {
        _remoteSessionActive = false;
        _currentUser = null;
        notifyListeners();
        return AuthOutcome.rejected(
          res['message']?.toString() ?? 'Resident request rejected.',
          user: user,
          society: society,

        );
      }
      final token = res['accessToken']?.toString();
      if (token != null && token.isNotEmpty) {
        _apiClient.setIdToken(token);
      }
      _remoteSociety = society;
      _currentUser = user;
      _remoteSessionActive = true;
      await syncSocietyDataFromBackend();
      notifyListeners();
      return AuthOutcome.authenticated(user, society);
    } on SocietyApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 400) {
        final localAttempt =
            loginWithResidentCode(residentCode: residentCode);
        if (localAttempt.status != AuthStatus.invalidCredentials) {
          return localAttempt;
        }
        return AuthOutcome.invalidCredentials(e.message);
      }
      return loginWithResidentCode(residentCode: residentCode);
    } catch (_) {
      return loginWithResidentCode(residentCode: residentCode);
    }
  }

  void _runRemote(Future<void> Function() action) {
    if (!_remoteSessionActive || !_apiClient.hasToken) return;
    unawaited(
      action().then((_) => syncSocietyDataFromBackend()).catchError((_) {}),
    );
  }

  Future<SocietyModel?> findSocietyByIdAsync(String societyId) async {
    try {
      final raw = await _apiClient.lookupSocietyPublic(societyId);
      return RemoteMappers.parseSociety({
        ...raw,
        'createdByUserId': '',
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      return _backend.findSocietyById(societyId);
    }
  }

  SocietyAuthException _mapApiAuthError(SocietyApiException e) {
    if (e.statusCode == 409) {
      return SocietyAuthException(
        e.message,
        code: SocietyAuthErrorCode.accountAlreadyExists,
      );
    }
    if (e.code == 'INVALID_INVITE_CODE') {
      return SocietyAuthException(
        e.message,
        code: SocietyAuthErrorCode.invalidInviteCode,
      );
    }
    if (e.code == 'INVALID_SOCIETY_ID' || e.statusCode == 404) {
      return SocietyAuthException(
        e.message,
        code: SocietyAuthErrorCode.invalidSocietyId,
      );
    }
    return SocietyAuthException(e.message);
  }

  Future<SocietyModel> verifySocietyAndInviteCodeAsync({
    required String societyId,
    required String inviteCode,
  }) async {
    try {
      final raw = await _apiClient.verifySocietyInvite(
        societyId: societyId,
        inviteCode: inviteCode,
      );
      return RemoteMappers.parseSociety({
        ...raw,
        'committeeInviteCode': inviteCode.trim().toUpperCase(),
        'createdByUserId': '',
        'createdAt': DateTime.now().toIso8601String(),
      });
    } on SocietyApiException catch (e) {
      if (e.hasStructuredBody) {
        throw _mapApiAuthError(e);
      }
      return verifySocietyAndInviteCode(
        societyId: societyId,
        inviteCode: inviteCode,
      );
    } catch (_) {
      return verifySocietyAndInviteCode(
        societyId: societyId,
        inviteCode: inviteCode,
      );
    }
  }

  Future<AuthOutcome> loginWithCredentialsAsync({
    required String identifier,
    required String password,
    bool rememberMe = false,
  }) async {
    _rememberMe = rememberMe;
    try {
      final res = await _apiClient.loginLocal(
        identifier: identifier,
        password: password,
      );
      final status = res['status']?.toString() ?? 'invalidCredentials';
      if (status == 'invalidCredentials') {
        final demoAttempt = _backend.authenticate(
          identifier: identifier,
          password: password,
        );
        if (demoAttempt.status != AuthStatus.invalidCredentials) {
          _remoteSessionActive = false;
          _currentUser =
              demoAttempt.isAuthenticated ? demoAttempt.user : null;
          if (demoAttempt.isAuthenticated && rememberMe) {
            _rememberedIdentifier = identifier.trim();
          }
          notifyListeners();
          return demoAttempt;
        }
        return AuthOutcome.invalidCredentials(
          res['message']?.toString() ?? 'Invalid email/mobile number or password.',
        );
      }

      final user = RemoteMappers.parseUser(
          (res['user'] as Map).cast<String, dynamic>());
      final society = RemoteMappers.parseSociety(
          (res['society'] as Map).cast<String, dynamic>());

      if (status == 'pendingApproval') {
        _remoteSessionActive = false;
        _currentUser = null;
        notifyListeners();
        return AuthOutcome.pendingApproval(user, society);
      }
      if (status == 'rejected') {
        _remoteSessionActive = false;
        _currentUser = null;
        notifyListeners();
        return AuthOutcome.rejected(
          res['message']?.toString() ?? 'Registration rejected.',
          user: user,
          society: society,
        );
      }

      final token = res['accessToken']?.toString();
      if (token != null && token.isNotEmpty) {
        _apiClient.setIdToken(token);
      }
      _remoteSociety = society;
      _currentUser = user;
      _remoteSessionActive = true;
      if (rememberMe) {
        _rememberedIdentifier = identifier.trim();
      }
      await syncSocietyDataFromBackend();
      notifyListeners();
      return AuthOutcome.authenticated(user, society);
    } catch (_) {
      return loginWithCredentials(
        identifier: identifier,
        password: password,
        rememberMe: rememberMe,
      );
    }
  }

  Future<({SocietyModel society, UserModel admin, List<UserModel> committeeMembers})>
      registerSocietyAsync({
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
    List<InitialCommitteeMemberDraft> committeeMembers = const [],
  }) async {
    try {
      final res = await _apiClient.registerSociety({
        'societyName': societyName.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        'buildingCount': ?buildingCount,
        'adminName': adminName.trim(),
        'adminEmail': adminEmail.trim(),
        'adminPhone': adminPhone.trim(),
        if (designation != null && designation.trim().isNotEmpty)
          'designation': designation.trim(),
        if (flatNumber != null && flatNumber.trim().isNotEmpty)
          'flatNumber': flatNumber.trim(),
        if (wing != null && wing.trim().isNotEmpty) 'wing': wing.trim(),
        'password': password,
        if (committeeMembers.isNotEmpty)
          'committeeMembers': committeeMembers

                            .map((m) {
                final flat = (m.flatNumber != null &&
                        m.flatNumber!.trim().isNotEmpty)
                    ? m.flatNumber!.trim()
                    : ((m.residentCode != null &&
                            m.residentCode!.trim().isNotEmpty)
                        ? m.residentCode!.trim().toUpperCase()
                        : null);

                return {
                  'name': m.name.trim(),
                  'email': m.email.trim(),
                  'phone': m.phone.trim(),
                  'designation': m.designation.trim(),
                  'flatNumber': ?flat,
                  if (m.residentCode != null &&
                      m.residentCode!.trim().isNotEmpty)
                    'residentCode': m.residentCode!.trim().toUpperCase(),
                  if (m.wing != null && m.wing!.trim().isNotEmpty)
                    'wing': m.wing!.trim(),
                  'password': m.password,
                };
              })
              .toList(),
      });
      final society = RemoteMappers.parseSociety(
          (res['society'] as Map).cast<String, dynamic>());
      final admin = RemoteMappers.parseUser(
          (res['admin'] as Map).cast<String, dynamic>());
      final members = (res['committeeMembers'] as List? ?? const [])
          .map((e) => RemoteMappers.parseUser((e as Map).cast<String, dynamic>()))
          .toList();
      final token = res['accessToken']?.toString();
      if (token != null && token.isNotEmpty) {
        _apiClient.setIdToken(token);
      }
      _remoteSociety = society;
      _currentUser = admin;
      _remoteSessionActive = true;
      await syncSocietyDataFromBackend();
      notifyListeners();
      return (society: society, admin: admin, committeeMembers: members);
    } on SocietyApiException catch (e) {
      if (e.hasStructuredBody) {
        throw _mapApiAuthError(e);
      }
      return registerSociety(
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
        committeeMembers: committeeMembers,
      );
    } catch (_) {
      return registerSociety(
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
        committeeMembers: committeeMembers,
      );
    }
  }

  Future<({UserModel user, SocietyModel society})> registerResidentAsync({
    required String name,
    required String email,
    required String phone,
    required String societyId,
    String? wing,
    required String flatNumber,
    String? residentCode,
    OwnershipStatus ownershipStatus = OwnershipStatus.owner,
    required String password,
  }) async {
    try {
      final res = await _apiClient.registerResident({
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'societyId': societyId.trim().toUpperCase(),
        'wing': ?wing?.trim().isNotEmpty == true ? wing!.trim() : null,
        'flatNumber': flatNumber.trim(),
        if (residentCode != null && residentCode.trim().isNotEmpty)
          'residentCode': residentCode.trim().toUpperCase(),
        'ownershipStatus': ownershipStatus.name,
        'password': password,
      });
      final user = RemoteMappers.parseUser(
          (res['user'] as Map).cast<String, dynamic>());
      final society = RemoteMappers.parseSociety({
        ...(res['society'] as Map).cast<String, dynamic>(),
        'createdByUserId': '',
        'createdAt': DateTime.now().toIso8601String(),
      });
      _remoteSessionActive = false;
      _currentUser = null;
      notifyListeners();
      return (user: user, society: society);
    } on SocietyApiException catch (e) {
      if (e.hasStructuredBody) {
        throw _mapApiAuthError(e);
      }
      return registerResident(
        name: name,
        email: email,
        phone: phone,
        societyId: societyId,
        wing: wing,
        flatNumber: flatNumber,
        residentCode: residentCode,
        ownershipStatus: ownershipStatus,
        password: password,
      );
    } catch (_) {
      return registerResident(
        name: name,
        email: email,
        phone: phone,
        societyId: societyId,
        wing: wing,
        flatNumber: flatNumber,
        residentCode: residentCode,
        ownershipStatus: ownershipStatus,
        password: password,
      );
    }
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

  Future<({UserModel user, SocietyModel society})>
      registerCommitteeApplicantAsync({
    required String societyId,
    required String inviteCode,
    required String name,
    required String email,
    required String phone,
    required String flatNumber,
    String? wing,
    required CommitteePosition requestedPosition,
    required String password,
  }) async {
    try {
      final res = await _apiClient.registerCommitteeApplicant({
        'societyId': societyId.trim().toUpperCase(),
        'inviteCode': inviteCode.trim().toUpperCase(),
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'flatNumber': flatNumber.trim(),
        'wing': ?wing?.trim().isNotEmpty == true ? wing!.trim() : null,
        'requestedPosition': requestedPosition.label,
        'password': password,
      });
      final user = RemoteMappers.parseUser(
          (res['user'] as Map).cast<String, dynamic>());
      final society = RemoteMappers.parseSociety({
        ...(res['society'] as Map).cast<String, dynamic>(),
        'createdByUserId': '',
        'createdAt': DateTime.now().toIso8601String(),
      });
      _remoteSessionActive = false;
      _currentUser = null;
      notifyListeners();
      return (user: user, society: society);
    } on SocietyApiException catch (e) {
      if (e.hasStructuredBody) {
        throw _mapApiAuthError(e);
      }
      return registerCommitteeApplicant(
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
    } catch (_) {
      return registerCommitteeApplicant(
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
    }
  }

  void logout() {
    _currentUser = null;
    _remoteSociety = null;
    _remoteSessionActive = false;
    _apiClient.setIdToken(null);
    _remoteAnnouncements = const [];
    _remoteDocuments = const [];
    _remoteTransactions = const [];
    _remoteMaintenanceDues = const [];
    _remoteComplaints = const [];
    _remoteParkingSlots = const [];
    _remotePropertyListings = const [];
    _remoteStaff = const [];
    _remoteDomesticWorkers = const [];
    _remoteEmergencyContacts = const [];
    _remoteSupportIssues = const [];
    _remoteVoiceMessages = const [];
    _remoteResidents = const [];
    _remoteCommitteeMembers = const [];
    _remoteCommitteeApplicants = const [];
    _remoteAiChat = DummyData.initialAiChat();
    _remoteElectricityBills = const [];
    _remoteCommunityMessages = const [];
    _remoteNotifications = const [];
    _remoteAnalyticsSummary = null;
    if (_firebaseSync.isAvailable) {
      unawaited(_firebaseSync.signOut());
    }
    notifyListeners();
  }

  /// Authenticates against Firebase Authentication and synchronizes user role,
  /// approval status, and society profile via the FastAPI `/session-sync` API.
  Future<Map<String, dynamic>> loginWithRemoteBackend({
    required String email,
    required String password,
  }) async {
    final token = await _firebaseSync.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (token != null) {
      _apiClient.setIdToken(token);
    }
    final syncPayload = await _apiClient.sessionSync();
    await syncSocietyDataFromBackend();
    return syncPayload;
  }

  /// Fetches live society data from the authenticated FastAPI backend.
  Future<void> syncSocietyDataFromBackend() async {
    if (!_apiClient.hasToken) return;
    final futures = <Future<dynamic>>[
      _apiClient.listAnnouncements(),
      _apiClient.listDocuments(),
      _apiClient.listTransactions(),
      _apiClient.listMaintenanceDues(),
      _apiClient.listComplaints(),
      _apiClient.listParkingSlots(),
      _apiClient.listProperties(),
      _apiClient.listStaff(),
      _apiClient.listWorkers(),
      _apiClient.listEmergencyContacts(),
      _apiClient.listElectricityBills(),
      _apiClient.listCommunityMessages(),
      _apiClient.listNotifications(),
      _apiClient.getAnalyticsSummary(),
      if (isCommittee) _apiClient.listResidents() else Future.value(<Map<String, dynamic>>[]),
      if (isCommittee) _apiClient.listCommittee() else Future.value(<Map<String, dynamic>>[]),
      if (isCommittee)
        _apiClient.listCommitteeApplicants()
      else
        Future.value(<Map<String, dynamic>>[]),
      _apiClient.listSupportIssues(),
      _apiClient.listVoiceMessages(),
    ];
    final res = await Future.wait(futures);
    _remoteAnnouncements = (res[0] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseAnnouncement)
        .toList();
    _remoteDocuments = (res[1] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseDocument)
        .toList();
    _remoteTransactions = (res[2] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseTransaction)
        .toList();
    _remoteMaintenanceDues = (res[3] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseMaintenanceDue)
        .toList();
    _remoteComplaints = (res[4] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseComplaint)
        .toList();
    _remoteParkingSlots = (res[5] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseParkingSlot)
        .toList();
    _remotePropertyListings = (res[6] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseProperty)
        .toList();
    _remoteStaff = (res[7] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseStaff)
        .toList();
    _remoteDomesticWorkers = (res[8] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseWorker)
        .toList();
    _remoteEmergencyContacts = (res[9] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseEmergencyContact)
        .toList();
    _remoteElectricityBills = res[10] as List<Map<String, dynamic>>;
    _remoteCommunityMessages = res[11] as List<Map<String, dynamic>>;
    _remoteNotifications = res[12] as List<Map<String, dynamic>>;
    _remoteAnalyticsSummary = res[13] as Map<String, dynamic>;
    if (isCommittee) {
      _remoteResidents = (res[14] as List<Map<String, dynamic>>)
          .map(RemoteMappers.parseUser)
          .toList();
      _remoteCommitteeMembers = (res[15] as List<Map<String, dynamic>>)
          .map(RemoteMappers.parseUser)
          .toList();
      _remoteCommitteeApplicants = (res[16] as List<Map<String, dynamic>>)
          .map(RemoteMappers.parseUser)
          .toList();
    }
    _remoteSupportIssues = (res[17] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseSupportIssue)
        .toList();
    _remoteVoiceMessages = (res[18] as List<Map<String, dynamic>>)
        .map(RemoteMappers.parseVoiceMessage)
        .toList();
    notifyListeners();
  }

  Future<Map<String, dynamic>> registerSocietyRemote(
    Map<String, dynamic> payload,
  ) =>
      _apiClient.registerSociety(payload);

  Future<Map<String, dynamic>> registerResidentRemote(
    Map<String, dynamic> payload,
  ) =>
      _apiClient.registerResident(payload);

  Future<Map<String, dynamic>> postCommunityMessageRemote({
    required String text,
    String roomId = 'general',
  }) async {
    final msg = await _apiClient.postCommunityMessage(text: text, roomId: roomId);
    _remoteCommunityMessages = [..._remoteCommunityMessages, msg];
    notifyListeners();
    return msg;
  }

  Future<({ComplaintCategory category, ComplaintPriority priority, double confidence})>
      classifyComplaintRemote(String title, String description) =>
          AiService.predictComplaintRemote(_apiClient, title, description);

  Future<AiChatReply> sendAiChatRemote(String message) =>
      AiService.sendChatRemote(
        _apiClient,
        message: message,
        language: _selectedLanguage,
      );

  Future<List<AiDocumentMatch>> searchDocumentsRemote(String query) =>
      AiService.searchDocumentsRemote(_apiClient, query, documents);

  // -------------------- RESIDENT VERIFICATION & COMMITTEE ACCESS --------------------

  List<UserModel> get societyResidents => !isCommittee
      ? const []
      : (_remoteSessionActive
          ? _remoteResidents
          : _backend.getResidentsForSociety(_actorId));

  int get pendingResidentsCount => !isCommittee
      ? 0
      : (_remoteSessionActive
          ? _remoteResidents
              .where((r) => r.approvalStatus == ApprovalStatus.pending)
              .length
          : _backend.getPendingResidentsCount(_actorId));

  List<UserModel> get societyCommitteeMembers => !isCommittee
      ? const []
      : (_remoteSessionActive
          ? _remoteCommitteeMembers
          : _backend.getCommitteeMembersForSociety(_actorId));

  List<UserModel> get societyCommitteeApplicants => !isCommittee
      ? const []
      : (_remoteSessionActive
          ? _remoteCommitteeApplicants
          : _backend.getCommitteeApplicantsForSociety(_actorId));

  int get pendingCommitteeCount => !isCommittee
      ? 0
      : (_remoteSessionActive
          ? _remoteCommitteeApplicants
              .where((u) => u.approvalStatus == ApprovalStatus.pending)
              .length
          : _backend.getPendingCommitteeCount(_actorId));

  UserModel reviewCommitteeApplicant({
    required String userId,
    required bool approve,
    String? assignedDesignation,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) {
    if (_remoteSessionActive) {
      final idx = _remoteCommitteeApplicants.indexWhere((a) => a.id == userId);
      final target = idx != -1 ? _remoteCommitteeApplicants[idx] : _currentUser!;
      final updated = target.copyWith(
        role: approve ? UserRole.committee : UserRole.resident,
        approvalStatus:
            approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
        designation: approve
            ? (assignedDesignation ?? target.requestedPosition)
            : null,
        clearRequestedPosition: true,
        canVerifyResidents: approve ? canVerifyResidents : false,
        canManageCommittee: approve ? canManageCommittee : false,
        isSocietyAdmin: approve ? canManageCommittee : false,
      );
      _remoteCommitteeApplicants =
          _remoteCommitteeApplicants.where((a) => a.id != userId).toList();
      if (approve) {
        _remoteCommitteeMembers = [..._remoteCommitteeMembers, updated];
      }
      _runRemote(
        () => _apiClient.reviewCommitteeApplicant(userId, {
          'approve': approve,
          'assignedDesignation': ?assignedDesignation,
          'canVerifyResidents': canVerifyResidents,
          'canManageCommittee': canManageCommittee,
        }),
      );
      notifyListeners();
      return updated;
    }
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
    if (_remoteSessionActive && _remoteSociety != null) {
      final prefix = _remoteSociety!.id.replaceAll(RegExp(r'[^A-Z0-9]'), '');
      final p = prefix.length >= 4 ? prefix.substring(0, 4) : prefix;
      final provisional = '$p-CMT-${DateTime.now().millisecond.toString().padLeft(4, '0')}';
      _remoteSociety = _remoteSociety!.copyWith(committeeInviteCode: provisional);
      unawaited(
        _apiClient.regenerateInviteCode().then((res) {
          final realCode = res['committeeInviteCode']?.toString();
          if (realCode != null && realCode.isNotEmpty && _remoteSociety != null) {
            _remoteSociety = _remoteSociety!.copyWith(committeeInviteCode: realCode);
            notifyListeners();
          }
        }).catchError((_) {}),
      );
      notifyListeners();
      return provisional;
    }
    final code = _backend.regenerateCommitteeInviteCode(_actorId);
    notifyListeners();
    return code;
  }

  Future<void> refreshMembersAsync() async {
    if (!_remoteSessionActive || !isCommittee) return;
    _isLoadingMembers = true;
    _memberSyncError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _apiClient.listResidents(),
        _apiClient.listCommittee(),
        _apiClient.listCommitteeApplicants(),
      ]);
      _remoteResidents = res[0].map(RemoteMappers.parseUser).toList();
      _remoteCommitteeMembers = res[1].map(RemoteMappers.parseUser).toList();
      _remoteCommitteeApplicants = res[2].map(RemoteMappers.parseUser).toList();
    } on SocietyApiException catch (e) {
      _memberSyncError = e.message;
    } catch (_) {
      _memberSyncError = 'Unable to refresh member directory.';
    } finally {
      _isLoadingMembers = false;
      notifyListeners();
    }
  }

  UserModel reviewResidentRegistration({
    required String userId,
    required bool approve,
  }) {
    if (_remoteSessionActive) {
      final idx = _remoteResidents.indexWhere((r) => r.id == userId);
      final target = idx != -1 ? _remoteResidents[idx] : _currentUser!;
      if (target.approvalStatus != ApprovalStatus.pending) {
        throw SocietyAccessException(
          'This resident request has already been processed as ${target.approvalStatus.label}.',
        );
      }
      final updated = target.copyWith(
        approvalStatus:
            approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
      );
      if (idx != -1) {
        _remoteResidents = [
          ..._remoteResidents.take(idx),
          updated,
          ..._remoteResidents.skip(idx + 1),
        ];
      }
      _runRemote(() => _apiClient.reviewResident(userId, approve));
      notifyListeners();
      return updated;
    }
    final updated = _backend.reviewResident(
      actorUserId: _actorId,
      targetUserId: userId,
      approve: approve,
    );
    notifyListeners();
    return updated;
  }

  Future<UserModel> reviewResidentRegistrationAsync({
    required String userId,
    required bool approve,
  }) async {
    if (_remoteSessionActive) {
      if (!canVerifyResidents) {
        throw const SocietyAccessException(
          'You do not have permission to review resident requests.',
        );
      }
      try {
        final raw = await _apiClient.reviewResident(userId, approve);
        final updated = RemoteMappers.parseUser(raw);
        final idx = _remoteResidents.indexWhere((r) => r.id == userId);
        if (idx != -1) {
          _remoteResidents = [
            ..._remoteResidents.take(idx),
            updated,
            ..._remoteResidents.skip(idx + 1),
          ];
        }
        await refreshMembersAsync();
        return updated;
      } on SocietyApiException catch (e) {
        await refreshMembersAsync();
        throw SocietyAccessException(e.message);
      }
    }
    return reviewResidentRegistration(userId: userId, approve: approve);
  }


  UserModel reviewCommitteeMember({
    required String memberId,
    required bool approve,
  }) {
    if (_remoteSessionActive) {
      if (!isBuildingAdmin) {
        throw const SocietyAccessException(
          'Only the Building Admin can approve or reject committee members.',
        );
      }
      final idx = _remoteCommitteeMembers.indexWhere((m) => m.id == memberId);
      if (idx == -1) {
        throw const SocietyAccessException('Committee member record not found.');
      }
      final target = _remoteCommitteeMembers[idx];
      if (target.approvalStatus != ApprovalStatus.pending) {
        throw SocietyAccessException(
          'This committee approval request has already been processed as ${target.approvalStatus.label}.',
        );
      }
      final updated = target.copyWith(
        approvalStatus:
            approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
        canVerifyResidents: approve,
        canManageCommittee: false,
        isSocietyAdmin: false,
      );
      _remoteCommitteeMembers = [
        ..._remoteCommitteeMembers.take(idx),
        updated,
        ..._remoteCommitteeMembers.skip(idx + 1),
      ];
      _runRemote(() => _apiClient.reviewCommitteeMember(memberId, approve));
      notifyListeners();
      return updated;
    }
    final updated = _backend.reviewCommitteeMember(
      actorUserId: _actorId,
      targetMemberId: memberId,
      approve: approve,
    );
    notifyListeners();
    return updated;
  }


    Future<UserModel> reviewCommitteeMemberAsync({
    required String memberId,
    required bool approve,
  }) async {
    if (_remoteSessionActive) {
      if (!isBuildingAdmin) {
        throw const SocietyAccessException(
          'Only the Building Admin can approve or reject committee members.',
        );
      }
      try {
        final raw = await _apiClient.reviewCommitteeMember(memberId, approve);
        final updated = RemoteMappers.parseUser(raw);
        await refreshMembersAsync();
        return updated;
      } on SocietyApiException catch (e) {
        await refreshMembersAsync();
        throw SocietyAccessException(e.message);
      }
    }
    return reviewCommitteeMember(memberId: memberId, approve: approve);
  }

  Future<UserModel> reviewCommitteeApplicantAsync({
    required String userId,
    required bool approve,
    String? assignedDesignation,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) async {
    if (_remoteSessionActive) {
      if (!isBuildingAdmin) {
        throw const SocietyAccessException(
          'Only the Building Admin can review committee requests.',
        );
      }
      try {
        final raw = await _apiClient.reviewCommitteeApplicant(userId, {
          'approve': approve,
          'assignedDesignation': ?assignedDesignation,
          'canVerifyResidents': canVerifyResidents,
          'canManageCommittee': false,
        });
        final updated = RemoteMappers.parseUser(raw);
        await refreshMembersAsync();
        return updated;
      } on SocietyApiException catch (e) {
        await refreshMembersAsync();
        throw SocietyAccessException(e.message);
      }
    }
    return reviewCommitteeApplicant(
      userId: userId,
      approve: approve,
      assignedDesignation: assignedDesignation,
      canVerifyResidents: canVerifyResidents,
      canManageCommittee: canManageCommittee,
    );
  }

  Future<UserModel> updateCommitteeDesignationAsync({
    required String memberId,
    required String designation,
  }) async {
    if (_remoteSessionActive) {
      if (!isBuildingAdmin) {
        throw const SocietyAccessException(
          'Only the Building Admin can change committee designations.',
        );
      }
      final idx = _remoteCommitteeMembers.indexWhere((m) => m.id == memberId);
      if (idx == -1) {
        throw const SocietyAccessException('Committee member record not found.');
      }
      final target = _remoteCommitteeMembers[idx];
      if (target.id == _currentUser?.id ||
          target.id == currentSociety?.buildingAdminId) {
        throw const SocietyAccessException(
          'Building Admin designation cannot be changed here.',
        );
      }
      if (!target.isApproved) {
        throw const SocietyAccessException(
          'Approve this committee member before changing their designation.',
        );
      }
      try {
        await _apiClient.promoteResident(memberId, {
          'designation': designation,
          'canVerifyResidents': target.canVerifyResidents,
          'canManageCommittee': false,
        });
        if (!target.canVerifyResidents) {
          await _apiClient.updateCommitteePermissions(memberId, {
            'canVerifyResidents': false,
            'canManageCommittee': false,
          });
        }
        await refreshMembersAsync();
        return _remoteCommitteeMembers.firstWhere(
          (m) => m.id == memberId,
          orElse: () => target.copyWith(designation: designation),
        );
      } on SocietyApiException catch (e) {
        throw SocietyAccessException(e.message);
      }
    }
    final updated = _backend.updateCommitteeDesignation(
      actorUserId: _actorId,
      memberId: memberId,
      designation: designation,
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
    if (_remoteSessionActive) {
      final provisional = UserModel(
        id: 'tmp_${DateTime.now().millisecondsSinceEpoch}',
        societyId: _remoteSociety?.id ?? AppConstants.defaultSocietyId,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        flatNumber: flatNumber?.trim().toUpperCase() ?? 'Committee',
        wing: wing ?? 'Main',
        role: UserRole.committee,
        approvalStatus: ApprovalStatus.approved,
        designation: designation.trim(),
        isSocietyAdmin: canManageCommittee,
        canVerifyResidents: canVerifyResidents,
        canManageCommittee: canManageCommittee,
      );
      _remoteCommitteeMembers = [..._remoteCommitteeMembers, provisional];
      _runRemote(
        () => _apiClient.addCommitteeMember({
          'name': name,
          'email': email,
          'phone': phone,
          'designation': designation,
          'flatNumber': ?flatNumber,
          'wing': ?wing,
          'password': password,
          'canVerifyResidents': canVerifyResidents,
          'canManageCommittee': canManageCommittee,
        }),
      );
      notifyListeners();
      return provisional;
    }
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
    if (_remoteSessionActive) {
      final idx = _remoteResidents.indexWhere((r) => r.id == residentId);
      final target = idx != -1 ? _remoteResidents[idx] : _currentUser!;
      final promoted = target.copyWith(
        role: UserRole.committee,
        designation: designation,
        isSocietyAdmin: canManageCommittee,
        canVerifyResidents: canVerifyResidents,
        canManageCommittee: canManageCommittee,
      );
      _remoteResidents = _remoteResidents.where((r) => r.id != residentId).toList();
      _remoteCommitteeMembers = [..._remoteCommitteeMembers, promoted];
      _runRemote(
        () => _apiClient.promoteResident(residentId, {
          'designation': designation,
          'canVerifyResidents': canVerifyResidents,
          'canManageCommittee': canManageCommittee,
        }),
      );
      notifyListeners();
      return promoted;
    }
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
    if (_remoteSessionActive) {
      final idx = _remoteCommitteeMembers.indexWhere((m) => m.id == memberId);
      final target = idx != -1 ? _remoteCommitteeMembers[idx] : _currentUser!;
      final updated = target.copyWith(
        canVerifyResidents: canVerifyResidents,
        canManageCommittee: canManageCommittee,
        isSocietyAdmin: canManageCommittee,
      );
      if (idx != -1) {
        _remoteCommitteeMembers = [
          ..._remoteCommitteeMembers.take(idx),
          updated,
          ..._remoteCommitteeMembers.skip(idx + 1),
        ];
      }
      _runRemote(
        () => _apiClient.updateCommitteePermissions(memberId, {
          'canVerifyResidents': canVerifyResidents,
          'canManageCommittee': canManageCommittee,
        }),
      );
      notifyListeners();
      return updated;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.createAnnouncement({
          'title': title,
          'message': message,
          'category': category,
          'audience': audience,
          'isPinned': isPinned,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.updateAnnouncement(updated.id, {
          'title': updated.title,
          'message': updated.message,
          'category': updated.category,
          'audience': updated.audience,
          'isPinned': updated.isPinned,
        }),
      );
      return;
    }
    _backend.updateAnnouncement(_actorId, updated);
    notifyListeners();
  }

  void deleteAnnouncement(String id) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.deleteAnnouncement(id));
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.createDocument({
          'title': title,
          'type': type.name,
          'summary': summary,
          'content': content,
          'fileName': fileName,
          'tags': tags,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.deleteDocument(id));
      return;
    }
    _backend.deleteDocument(_actorId, id);
    notifyListeners();
  }

  // -------------------- ACCOUNTS & MAINTENANCE DUES --------------------

  void payMaintenanceDue(String dueId) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.payMaintenanceDue(dueId));
      return;
    }
    _backend.payMaintenanceDue(_actorId, dueId);
    notifyListeners();
  }

  void toggleDueStatus(String dueId) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.toggleMaintenanceDue(dueId));
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.addTransaction({
          'title': title,
          'description': description,
          'category': category,
          'amount': amount,
          'type': type.name,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.createComplaint({
          'title': title,
          'description': description,
          'category': category.name,
          'priority': priority.name,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.updateComplaint(id, {
          if (status != null) 'status': status.name,
          if (priority != null) 'priority': priority.name,
          if (category != null) 'category': category.name,
          'assignedTo': ?assignedTo,
          'committeeRemark': ?committeeRemark,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.allocateParkingSlot(slotId, {
          'status': status.name,
          'flatNumber': ?flatNumber,
          'ownerName': ?ownerName,
          'vehicleNumber': ?vehicleNumber,
          'vehicleModel': ?vehicleModel,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.createParkingSlot({
          'slotCode': slotCode,
          'level': level,
          'vehicleType': vehicleType.name,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.createProperty({
          'flatNumber': flatNumber,
          'wing': wing,
          'title': title,
          'type': type.name,
          'bhk': bhk,
          'areaSqFt': areaSqFt,
          'priceDisplay': priceDisplay,
          'furnishing': furnishing,
          'description': description,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.togglePropertyApproval(id));
      return;
    }
    _backend.togglePropertyApproval(_actorId, id);
    notifyListeners();
  }

  void togglePropertyAvailability(String id) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.togglePropertyAvailability(id));
      return;
    }
    _backend.togglePropertyAvailability(_actorId, id);
    notifyListeners();
  }

  void deletePropertyListing(String id) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.deleteProperty(id));
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.addStaff({
          'name': name,
          'role': role.name,
          'shift': shift,
          'gateOrZone': gateOrZone,
          'phone': phone,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.toggleStaffDuty(id));
      return;
    }
    _backend.toggleStaffDuty(_actorId, id);
    notifyListeners();
  }

  void removeStaffMember(String id) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.deleteStaff(id));
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(
        () => _apiClient.registerWorker({
          'name': name,
          'serviceType': serviceType,
          'phone': phone,
          'shiftTiming': shiftTiming,
          'idProofType': idProofType,
          'assignedFlats': ?flats,
        }),
      );
      return;
    }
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
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.verifyWorker(id));
      return;
    }
    _backend.toggleWorkerVerification(_actorId, id);
    notifyListeners();
  }

  void toggleWorkerCheckInOut(String id) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.checkinWorker(id));
      return;
    }
    _backend.toggleWorkerCheckInOut(_actorId, id);
    notifyListeners();
  }

  void removeDomesticWorker(String id) {
    if (_remoteSessionActive) {
      _runRemote(() => _apiClient.deleteWorker(id));
      return;
    }
    _backend.removeDomesticWorker(_actorId, id);
    notifyListeners();
  }

  // -------------------- AI ASSISTANT CHAT --------------------

  void sendAiChatMessage(String text) {
    if (_remoteSessionActive && _apiClient.hasToken) {
      final trimmed = text.trim();
      if (trimmed.isEmpty) return;
      _remoteAiChat = [
        ..._remoteAiChat,
        ChatMessageModel(
          id: 'u_${DateTime.now().millisecondsSinceEpoch}',
          text: trimmed,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      ];
      notifyListeners();
      unawaited(
        sendAiChatRemote(trimmed).then((reply) {
          _remoteAiChat = [
            ..._remoteAiChat,
            ChatMessageModel(
              id: 'b_${DateTime.now().millisecondsSinceEpoch}',
              text: reply.text,
              isUser: false,
              timestamp: DateTime.now(),
              suggestedActionLabel: reply.suggestedActionLabel,
              suggestedRouteKey: reply.suggestedRouteKey,
            ),
          ];
          notifyListeners();
        }).catchError((_) {}),
      );
      return;
    }
    _backend.sendAiChatMessage(
      _actorId,
      text,
      language: _selectedLanguage,
      pendingMaintenanceTotal: currentResidentPendingAmount,
    );
    notifyListeners();
  }

  void clearAiChat() {
    if (_remoteSessionActive) {
      _remoteAiChat = DummyData.initialAiChat();
      notifyListeners();
      return;
    }
    _backend.clearAiChat(_actorId);
    notifyListeners();
  }

  // -------------------- HELP & SUPPORT + VOICE MESSAGES --------------------

  Future<void> refreshSupportData() async {
    if (!_remoteSessionActive) return;
    final res = await Future.wait([
      _apiClient.listSupportIssues(),
      _apiClient.listVoiceMessages(),
    ]);
    _remoteSupportIssues =
        res[0].map(RemoteMappers.parseSupportIssue).toList();
    _remoteVoiceMessages =
        res[1].map(RemoteMappers.parseVoiceMessage).toList();
    notifyListeners();
  }

  Future<SupportIssueModel> createSupportIssue({
    required String category,
    required String subject,
    required String description,
    String priority = 'medium',
  }) async {
    if (_remoteSessionActive) {
      final raw = await _apiClient.createSupportIssue({
        'category': category,
        'subject': subject,
        'description': description,
        'priority': priority,
      });
      final created = RemoteMappers.parseSupportIssue(raw);
      _remoteSupportIssues = [created, ..._remoteSupportIssues];
      notifyListeners();
      return created;
    }
    final now = DateTime.now();
    final created = SupportIssueModel(
      id: 'sup_${now.millisecondsSinceEpoch}',
      societyId: currentSociety?.id ?? AppConstants.defaultSocietyId,
      userId: _actorId ?? '',
      userName: currentUser?.name ?? 'Resident',
      flatNumber: currentUser?.flatNumber ?? '',
      category: category,
      subject: subject,
      description: description,
      priority: priority,
      status: SupportIssueStatus.open,
      createdAt: now,
      updatedAt: now,
    );
    _localSupportIssues.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<SupportIssueModel> updateSupportIssueStatus({
    required String issueId,
    required SupportIssueStatus status,
    String? resolutionNote,
  }) async {
    if (_remoteSessionActive) {
      final raw = await _apiClient.updateSupportIssue(issueId, {
        'status': status.wireValue,
        'resolutionNote': resolutionNote,
      });
      final updated = RemoteMappers.parseSupportIssue(raw);
      _remoteSupportIssues = _remoteSupportIssues
          .map((item) => item.id == issueId ? updated : item)
          .toList();
      notifyListeners();
      return updated;
    }
    final idx = _localSupportIssues.indexWhere((i) => i.id == issueId);
    if (idx < 0) {
      throw StateError('Support issue not found.');
    }
    final updated = _localSupportIssues[idx].copyWith(
      status: status,
      resolutionNote: resolutionNote,
      updatedAt: DateTime.now(),
    );
    _localSupportIssues[idx] = updated;
    notifyListeners();
    return updated;
  }

  Future<VoiceMessageModel> submitVoiceMessage({
    required String title,
    required String transcript,
    String roomId = 'general',
    String recipientScope = 'society',
    int durationSeconds = 0,
    String? audioBase64,
    String mimeType = 'audio/m4a',
  }) async {
    if (_remoteSessionActive) {
      final raw = await _apiClient.createVoiceMessage({
        'roomId': roomId,
        'recipientScope': recipientScope,
        'title': title,
        'transcript': transcript,
        'audioBase64': audioBase64,
        'mimeType': mimeType,
        'durationSeconds': durationSeconds,
      });
      final created = RemoteMappers.parseVoiceMessage(raw);
      _remoteVoiceMessages = [created, ..._remoteVoiceMessages];
      notifyListeners();
      return created;
    }
    final now = DateTime.now();
    final created = VoiceMessageModel(
      id: 'vmsg_${now.millisecondsSinceEpoch}',
      societyId: currentSociety?.id ?? AppConstants.defaultSocietyId,
      senderId: _actorId ?? '',
      senderName: currentUser?.name ?? 'Resident',
      senderRole: currentUser?.role.name ?? 'resident',
      flatNumber: currentUser?.flatNumber ?? '',
      roomId: roomId,
      recipientScope: recipientScope,
      title: title,
      transcript: transcript,
      audioBase64: audioBase64,
      mimeType: mimeType,
      durationSeconds: durationSeconds,
      createdAt: now,
    );
    _localVoiceMessages.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<void> deleteVoiceMessage(String messageId) async {
    if (_remoteSessionActive) {
      await _apiClient.deleteVoiceMessage(messageId);
      _remoteVoiceMessages =
          _remoteVoiceMessages.where((m) => m.id != messageId).toList();
      notifyListeners();
      return;
    }
    _localVoiceMessages.removeWhere((m) => m.id == messageId);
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

  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }
}
