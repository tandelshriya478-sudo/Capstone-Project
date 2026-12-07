import 'dart:convert';
import 'dart:math';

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
import '../models/user_model.dart';
import 'ai_service.dart';

enum SocietyAuthErrorCode {
  validationError,
  invalidSocietyId,
  invalidInviteCode,
  accountAlreadyExists,
}

class SocietyAuthException implements Exception {
  final String message;
  final SocietyAuthErrorCode code;
  const SocietyAuthException(
    this.message, {
    this.code = SocietyAuthErrorCode.validationError,
  });

  @override
  String toString() => message;
}

class SocietyAccessException implements Exception {
  final String message;
  const SocietyAccessException(this.message);

  @override
  String toString() => message;
}

enum AuthStatus {
  authenticated,
  pendingApproval,
  rejected,
  invalidCredentials,
}

class AuthOutcome {
  final AuthStatus status;
  final UserModel? user;
  final SocietyModel? society;
  final String? message;

  const AuthOutcome._({
    required this.status,
    this.user,
    this.society,
    this.message,
  });

  factory AuthOutcome.authenticated(UserModel user, SocietyModel society) =>
      AuthOutcome._(
        status: AuthStatus.authenticated,
        user: user,
        society: society,
      );

  factory AuthOutcome.pendingApproval(UserModel user, SocietyModel society) =>
      AuthOutcome._(
        status: AuthStatus.pendingApproval,
        user: user,
        society: society,
        message: user.role == UserRole.committee
            ? 'Your committee membership for ${society.name} (${society.id}) is awaiting Building Admin approval.'
            : 'Your resident registration for ${society.name} (${society.id}) is pending committee approval.',
      );

  factory AuthOutcome.rejected(
    String message, {
    UserModel? user,
    SocietyModel? society,
  }) =>
      AuthOutcome._(
        status: AuthStatus.rejected,
        user: user,
        society: society,
        message: message,
      );

  factory AuthOutcome.invalidCredentials(String message) => AuthOutcome._(
        status: AuthStatus.invalidCredentials,
        message: message,
      );

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

class InitialCommitteeMemberDraft {
  final String name;
  final String email;
  final String phone;
  final String designation;
  final String? flatNumber;

  final String? residentCode;

  final String? wing;
  final String password;

  const InitialCommitteeMemberDraft({
    required this.name,
    required this.email,
    required this.phone,
    this.designation = 'Committee Member',
    this.flatNumber,
    this.residentCode,
    this.wing,
    required this.password,
  });
}

class _UserAuthRecord {
  final UserModel user;
  final String salt;
  final String passwordHash;

  const _UserAuthRecord({
    required this.user,
    required this.salt,
    required this.passwordHash,
  });

  _UserAuthRecord copyWith({UserModel? user}) => _UserAuthRecord(
        user: user ?? this.user,
        salt: salt,
        passwordHash: passwordHash,
      );
}

class _SocietyDataBucket {
  final double openingBalance;
  final int baseFlats;
  final int baseResidents;

  List<AnnouncementModel> announcements;
  List<SocietyDocumentModel> documents;
  List<AccountTransactionModel> transactions;
  List<MaintenanceDueModel> maintenanceDues;
  List<ComplaintModel> complaints;
  List<ParkingSlotModel> parkingSlots;
  List<PropertyListingModel> propertyListings;
  List<StaffMemberModel> staff;
  List<DomesticWorkerModel> domesticWorkers;
  List<EmergencyContactModel> emergencyContacts;
  final Map<String, List<ChatMessageModel>> chatMessagesByUserId = {};

  _SocietyDataBucket({
    required this.openingBalance,
    required this.baseFlats,
    required this.baseResidents,
    required this.announcements,
    required this.documents,
    required this.transactions,
    required this.maintenanceDues,
    required this.complaints,
    required this.parkingSlots,
    required this.propertyListings,
    required this.staff,
    required this.domesticWorkers,
    required this.emergencyContacts,
  });

  factory _SocietyDataBucket.empty() => _SocietyDataBucket(
        openingBalance: 0,
        baseFlats: 0,
        baseResidents: 0,
        announcements: [],
        documents: [],
        transactions: [],
        maintenanceDues: [],
        complaints: [],
        parkingSlots: [],
        propertyListings: [],
        staff: [],
        domesticWorkers: [],
        emergencyContacts: const [
          EmergencyContactModel(
            id: 'em_pub_112',
            title: 'Police Control Room',
            subtitle: 'National Emergency Helpline',
            phone: '112',
            category: 'Public Emergency',
          ),
          EmergencyContactModel(
            id: 'em_pub_101',
            title: 'Fire Brigade',
            subtitle: 'Emergency Fire & Rescue',
            phone: '101',
            category: 'Public Emergency',
          ),
          EmergencyContactModel(
            id: 'em_pub_108',
            title: 'Ambulance & Trauma Care',
            subtitle: 'Emergency Medical Services',
            phone: '108',
            category: 'Medical',
          ),
        ],
      );
}

/// Backend database & authorization service enforcing:
/// - Unique Society ID generation
/// - Common credential authentication (email or mobile + password hash)
/// - Role-based access control (RBAC)
/// - Strict society-level data isolation across multiple societies
class SocietyBackend {
  final Map<String, SocietyModel> _societies = {};
  final Map<String, _UserAuthRecord> _users = {};
  final Map<String, _SocietyDataBucket> _buckets = {};
  int _idSeq = 1;

  SocietyBackend() {
    _seedDefaultSociety();
  }

  void _seedDefaultSociety() {
    final defaultSociety = DummyData.demoSociety;
    _societies[defaultSociety.id] = defaultSociety;
    _buckets[defaultSociety.id] = _SocietyDataBucket(
      openingBalance: 2450000,
      baseFlats: DummyData.totalFlats,
      baseResidents: DummyData.totalResidents,
      announcements: DummyData.initialAnnouncements(),
      documents: DummyData.initialDocuments(),
      transactions: DummyData.initialTransactions(),
      maintenanceDues: DummyData.initialMaintenanceDues(),
      complaints: DummyData.initialComplaints(),
      parkingSlots: DummyData.initialParkingSlots(),
      propertyListings: DummyData.initialPropertyListings(),
      staff: DummyData.initialStaff(),
      domesticWorkers: DummyData.initialDomesticWorkers(),
      emergencyContacts: DummyData.initialEmergencyContacts(),
    );

    _insertUserWithPassword(DummyData.demoResident, 'Society@123');
    _insertUserWithPassword(DummyData.demoCommittee, 'Society@123');
    _insertUserWithPassword(DummyData.demoPendingResident, 'Society@123');
  }

  void _insertUserWithPassword(UserModel user, String password) {
    final salt = 'salt_${user.id}';
    _users[user.id] = _UserAuthRecord(
      user: user,
      salt: salt,
      passwordHash: _hashPassword(password, salt),
    );
  }

  // -------------------- CRYPTO / NORMALIZATION HELPERS --------------------

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  static String _normalizePhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  static String _hashPassword(String password, String salt) {
    // Iterative SHA-256 (pure Dart) so plaintext passwords are never stored.
    var digest = _sha256Hex('$salt::$password');
    for (var i = 0; i < 64; i++) {
      digest = _sha256Hex('$digest::$salt');
    }
    return digest;
  }

  static String _sha256Hex(String input) {
    final bytes = utf8.encode(input);
    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
      0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
      0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
      0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
      0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
      0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
      0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
      0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
      0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];
    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final bitLen = bytes.length * 8;
    final padded = <int>[...bytes, 0x80];
    while ((padded.length % 64) != 56) {
      padded.add(0);
    }
    for (var shift = 56; shift >= 0; shift -= 8) {
      padded.add((bitLen >> shift) & 0xff);
    }

    int rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < padded.length; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((padded[j] << 24) |
                (padded[j + 1] << 16) |
                (padded[j + 2] << 8) |
                padded[j + 3]) &
            0xffffffff;
      }
      for (var i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >>> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final sigma1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (h + sigma1 + ch + k[i] + w[i]) & 0xffffffff;
        final sigma0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (sigma0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    return [h0, h1, h2, h3, h4, h5, h6, h7]
        .map((v) => v.toRadixString(16).padLeft(8, '0'))
        .join();
  }

  String _nextId(String prefix) {
    _idSeq++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idSeq';
  }

  void _ensureUniqueCredentials(String email, String phone) {
    final normEmail = _normalizeEmail(email);
    final normPhone = _normalizePhone(phone);
    for (final rec in _users.values) {
      if (_normalizeEmail(rec.user.email) == normEmail) {
        throw const SocietyAuthException(
          'An account with this email address already exists.',
          code: SocietyAuthErrorCode.accountAlreadyExists,
        );
      }
      if (normPhone.isNotEmpty && _normalizePhone(rec.user.phone) == normPhone) {
        throw const SocietyAuthException(
          'An account with this mobile number already exists.',
          code: SocietyAuthErrorCode.accountAlreadyExists,
        );
      }
    }
  }

  // -------------------- SOCIETY ID & REGISTRATION --------------------

  /// Generates a unique Society ID such as `GVCHS001` from the society name.
  String generateUniqueSocietyId(String societyName) {
    final words = societyName
        .trim()
        .split(RegExp(r'\s+'))
        .map((w) => w.replaceAll(RegExp(r'[^a-zA-Z0-9]'), ''))
        .where((w) => w.isNotEmpty)
        .toList();

    String prefix;
    if (words.length >= 2) {
      prefix = words.map((w) => w[0].toUpperCase()).join();
    } else if (words.length == 1) {
      final only = words.first.toUpperCase();
      prefix = only.length >= 4 ? only.substring(0, 4) : only;
    } else {
      prefix = 'SOC';
    }

    if (prefix.length > 6) {
      prefix = prefix.substring(0, 6);
    }

    var seq = 1;
    while (true) {
      final candidate = '$prefix${seq.toString().padLeft(3, '0')}';
      if (!_societies.containsKey(candidate)) {
        return candidate;
      }
      seq++;
    }
  }

  SocietyModel? findSocietyById(String societyId) {
    final key = societyId.trim().toUpperCase();
    if (key.isEmpty) return null;
    return _societies[key];
  }

  String generateCommitteeInviteCode(String societyId) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    final token = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
    final prefix = societyId.length >= 3 ? societyId.substring(0, 3) : societyId;
    return '$prefix-CMT-$token';
  }

  SocietyModel verifySocietyAndInviteCode({
    required String societyId,
    required String inviteCode,
  }) {
    final society = findSocietyById(societyId);
    if (society == null) {
      throw const SocietyAuthException(
        'No registered society found for this Society ID.',
        code: SocietyAuthErrorCode.invalidSocietyId,
      );
    }
    if (inviteCode.trim().toUpperCase() !=
        society.committeeInviteCode.trim().toUpperCase()) {
      throw const SocietyAuthException(
        'The committee invitation code does not match this society.',
        code: SocietyAuthErrorCode.invalidInviteCode,
      );
    }
    return society;
  }

  List<SocietyModel> get registeredSocieties =>
      List.unmodifiable(_societies.values);

  static String normalizeCommitteeDesignation(String? raw) {
    final cleaned = (raw ?? '').trim();
    if (cleaned.isEmpty) return 'Committee Member';
    for (final allowed in AppConstants.committeeDesignations) {
      if (allowed.toLowerCase() == cleaned.toLowerCase()) {
        return allowed;
      }
    }
    throw SocietyAuthException(
      'Invalid designation "$cleaned". Allowed: ${AppConstants.committeeDesignations.join(', ')}.',
    );
  }

  String _generateUniqueResidentCode(String societyId, String flatNumber) {
    final cleanSoc = societyId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final cleanFlat =
        flatNumber.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final base = 'RES-$cleanSoc-${cleanFlat.isEmpty ? 'RES' : cleanFlat}';
    final existing = _users.values
        .map((r) => r.user.residentCode?.toUpperCase())
        .whereType<String>()
        .toSet();
    if (!existing.contains(base)) return base;
    var seq = 2;
    while (true) {
      final candidate = '$base-$seq';
      if (!existing.contains(candidate)) return candidate;
      seq++;
    }
  }

  /// Registers a new building/society, makes the registrant its Building Admin
  /// (`buildingAdminId`), and stores any added committee members as pending.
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
    final trimmedSocietyName = societyName.trim();
    if (trimmedSocietyName.isEmpty) {
      throw const SocietyAuthException('Society name is required.');
    }
    if (adminName.trim().isEmpty) {
      throw const SocietyAuthException('Administrator name is required.');
    }
    if (password.length < 6) {
      throw const SocietyAuthException(
        'Password must be at least 6 characters.',
      );
    }

    _ensureUniqueCredentials(adminEmail, adminPhone);
    final seenEmails = <String>{_normalizeEmail(adminEmail)};
    final seenPhones = <String>{_normalizePhone(adminPhone)};
    final validatedMembers = <(InitialCommitteeMemberDraft, String)>[];
    for (final m in committeeMembers) {
      if (m.name.trim().isEmpty) {
        throw const SocietyAuthException('Committee member name is required.');
      }
      if (m.password.length < 6) {
        throw const SocietyAuthException(
          'Committee member password must be at least 6 characters.',
        );
      }
      final normDesig = normalizeCommitteeDesignation(m.designation);
      final mEmail = _normalizeEmail(m.email);
      final mPhone = _normalizePhone(m.phone);
      if (!seenEmails.add(mEmail)) {
        throw SocietyAuthException('Duplicate email in registration: $mEmail');
      }
      if (mPhone.isNotEmpty && !seenPhones.add(mPhone)) {
        throw SocietyAuthException(
          'Duplicate mobile number in registration: ${m.phone}',
        );
      }
      _ensureUniqueCredentials(m.email, m.phone);
      validatedMembers.add((m, normDesig));
    }

    final societyId = generateUniqueSocietyId(trimmedSocietyName);
    final inviteCode = generateCommitteeInviteCode(societyId);
    final adminId = _nextId('usr_admin');
    final wings = SocietyModel.generateWings(buildingCount);
    final trimmedAddress =
        (address != null && address.trim().isNotEmpty) ? address.trim() : null;
    final now = DateTime.now();

    final society = SocietyModel(
      id: societyId,
      name: trimmedSocietyName,
      address: trimmedAddress,
      buildingCount: (buildingCount != null && buildingCount > 0)
          ? buildingCount
          : null,
      wings: wings,
      buildingAdminId: adminId,
      committeeInviteCode: inviteCode,
      createdByUserId: adminId,
      createdAt: now,
    );

    final resolvedWing = (wing != null && wing.trim().isNotEmpty)
        ? wing.trim()
        : (wings.isNotEmpty ? wings.first : 'Main');
    final resolvedFlat = (flatNumber != null && flatNumber.trim().isNotEmpty)
        ? flatNumber.trim().toUpperCase()
        : 'Office';

    final admin = UserModel(
      id: adminId,
      societyId: societyId,
      name: adminName.trim(),
      email: _normalizeEmail(adminEmail),
      phone: adminPhone.trim(),
      flatNumber: resolvedFlat,
      wing: resolvedWing,
      role: UserRole.committee,
      approvalStatus: ApprovalStatus.approved,
      designation: (designation != null && designation.trim().isNotEmpty)
          ? designation.trim()
          : 'Building Admin',

      createdAt: now,

      isSocietyAdmin: true,
      canVerifyResidents: true,
      canManageCommittee: true,
    );

    _societies[societyId] = society;
    _buckets[societyId] = _SocietyDataBucket.empty();
    _insertUserWithPassword(admin, password);

    final createdMembers = <UserModel>[];
    for (final (draft, normDesig) in validatedMembers) {
      final mWing = (draft.wing != null && draft.wing!.trim().isNotEmpty)
          ? draft.wing!.trim()
          : (wings.isNotEmpty ? wings.first : 'Main');

      final mFlat = (draft.flatNumber != null &&
              draft.flatNumber!.trim().isNotEmpty)
          ? draft.flatNumber!.trim().toUpperCase()
          : ((draft.residentCode != null &&
                  draft.residentCode!.trim().isNotEmpty)
              ? draft.residentCode!.trim().toUpperCase()
              : 'Committee');

      final mCode = (draft.residentCode != null &&
              draft.residentCode!.trim().isNotEmpty)
          ? draft.residentCode!.trim().toUpperCase()
          : null;

      final member = UserModel(
        id: _nextId('usr_com'),
        societyId: societyId,
        name: draft.name.trim(),
        email: _normalizeEmail(draft.email),
        phone: draft.phone.trim(),
        flatNumber: mFlat,
        wing: mWing,
        role: UserRole.committee,
        approvalStatus: ApprovalStatus.pending,
        designation: normDesig,
        residentCode: mCode,
        createdAt: now,
        isSocietyAdmin: false,
        canVerifyResidents: false,
        canManageCommittee: false,
      );
        isSocietyAdmin: false,
        canVerifyResidents: false,
        canManageCommittee: false,
      );
      _insertUserWithPassword(member, draft.password);
      createdMembers.add(member);
    }

    return (society: society, admin: admin, committeeMembers: createdMembers);
  }

  /// Registers a resident under an existing society with Pending Approval status.
  /// Residents can never self-assign the committee role.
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
    final normalizedSocietyId = societyId.trim().toUpperCase();
    final society = _societies[normalizedSocietyId];
    if (society == null) {
      throw const SocietyAuthException(
        'Invalid Society ID. Please enter a registered Society ID.',
        code: SocietyAuthErrorCode.invalidSocietyId,
      );
    }
    if (name.trim().isEmpty) {
      throw const SocietyAuthException('Full name is required.');
    }
    if (flatNumber.trim().isEmpty) {
      throw const SocietyAuthException('Flat number is required.');
    }
    if (password.length < 6) {
      throw const SocietyAuthException(
        'Password must be at least 6 characters.',
      );
    }

    _ensureUniqueCredentials(email, phone);


    final cleanedFlat = flatNumber.trim().toUpperCase();
    final resolvedCode =
        (residentCode != null && residentCode.trim().isNotEmpty)
            ? residentCode.trim().toUpperCase()
            : _generateUniqueResidentCode(society.id, cleanedFlat);


    final user = UserModel(
      id: _nextId('usr_res'),
      societyId: society.id,
      name: name.trim(),
      email: _normalizeEmail(email),
      phone: phone.trim(),
      flatNumber: cleanedFlat,
      wing: (wing != null && wing.trim().isNotEmpty) ? wing.trim() : 'N/A',
      role: UserRole.resident,
      approvalStatus: ApprovalStatus.pending,
      residentCode: resolvedCode,
      ownershipStatus: ownershipStatus,
      residentCode: resolvedCode,
      createdAt: DateTime.now(),
      isSocietyAdmin: false,
      canVerifyResidents: false,
      canManageCommittee: false,
    );

    _insertUserWithPassword(user, password);
    return (user: user, society: society);
  }

  /// Registers a committee member applicant after verifying both Society ID and
  /// Committee Invitation Code. The account remains Pending Verification until
  /// approved by an authorized society administrator who assigns the actual role.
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
    final society = verifySocietyAndInviteCode(
      societyId: societyId,
      inviteCode: inviteCode,
    );
    if (name.trim().isEmpty) {
      throw const SocietyAuthException('Full name is required.');
    }
    if (flatNumber.trim().isEmpty) {
      throw const SocietyAuthException('Flat number is required.');
    }
    if (password.length < 6) {
      throw const SocietyAuthException(
        'Password must be at least 6 characters.',
      );
    }

    _ensureUniqueCredentials(email, phone);

    final user = UserModel(
      id: _nextId('usr_com_req'),
      societyId: society.id,
      name: name.trim(),
      email: _normalizeEmail(email),
      phone: phone.trim(),
      flatNumber: flatNumber.trim().toUpperCase(),
      wing: (wing != null && wing.trim().isNotEmpty)
          ? wing.trim()
          : (society.wings.isNotEmpty ? society.wings.first : 'Main'),
      // Security: never assign committee role before authorized admin approval.
      role: UserRole.resident,
      approvalStatus: ApprovalStatus.pending,
      requestedPosition: requestedPosition.label,
      isSocietyAdmin: false,
      canVerifyResidents: false,
      canManageCommittee: false,
    );

    _insertUserWithPassword(user, password);
    return (user: user, society: society);
  }

  AuthOutcome loginWithResidentCode({required String residentCode}) {
    final code = residentCode.trim().toUpperCase();
    if (code.isEmpty) {
      return AuthOutcome.invalidCredentials('Resident Code is required.');
    }

    _UserAuthRecord? matched;
    for (final rec in _users.values) {
      if (rec.user.role == UserRole.resident &&
          (rec.user.residentCode ?? '').trim().toUpperCase() == code) {
        matched = rec;
        break;
      }
    }
    if (matched == null) {
      return AuthOutcome.invalidCredentials(
        'No resident found for Resident Code "$code".',
      );
    }
    final society = _societies[matched.user.societyId];
    if (society == null) {
      return AuthOutcome.invalidCredentials(
        'Associated building could not be found.',
      );
    }

    switch (matched.user.approvalStatus) {
      case ApprovalStatus.pending:
        return AuthOutcome.pendingApproval(matched.user, society);
      case ApprovalStatus.rejected:
        return AuthOutcome.rejected(
          'Your resident request for ${society.name} (${society.id}) was rejected.',
        );
      case ApprovalStatus.approved:
        return AuthOutcome.authenticated(matched.user, society);
    }
  }

  // -------------------- COMMON AUTHENTICATION --------------------

  AuthOutcome authenticate({
    required String identifier,
    required String password,
  }) {
    final trimmed = identifier.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      return AuthOutcome.invalidCredentials(
        'Please enter your registered email/mobile number and password.',
      );
    }

    final isEmail = trimmed.contains('@');
    final normEmail = _normalizeEmail(trimmed);
    final normPhone = _normalizePhone(trimmed);

    _UserAuthRecord? matched;
    for (final rec in _users.values) {
      if (isEmail) {
        if (_normalizeEmail(rec.user.email) == normEmail) {
          matched = rec;
          break;
        }
      } else {
        if (normPhone.isNotEmpty &&
            _normalizePhone(rec.user.phone) == normPhone) {
          matched = rec;
          break;
        }
      }
    }

    if (matched == null) {
      return AuthOutcome.invalidCredentials(
        'Invalid email/mobile number or password.',
      );
    }

    final expectedHash = _hashPassword(password, matched.salt);
    if (expectedHash != matched.passwordHash) {
      return AuthOutcome.invalidCredentials(
        'Invalid email/mobile number or password.',
      );
    }

    final society = _societies[matched.user.societyId];
    if (society == null) {
      return AuthOutcome.invalidCredentials(
        'Associated society could not be found.',
      );
    }

    switch (matched.user.approvalStatus) {
      case ApprovalStatus.pending:
        return AuthOutcome.pendingApproval(matched.user, society);
      case ApprovalStatus.rejected:
        return AuthOutcome.rejected(
          'Your registration request for ${society.name} (${society.id}) was rejected by the committee.',
          user: matched.user,
          society: society,
        );
      case ApprovalStatus.approved:
        return AuthOutcome.authenticated(matched.user, society);
    }
  }

  AuthOutcome loginWithResidentCode({required String residentCode}) {
    final cleaned = residentCode.trim().toUpperCase();
    if (cleaned.isEmpty) {
      return AuthOutcome.invalidCredentials('Please enter your Resident Code.');
    }
    UserModel? matched;
    for (final rec in _users.values) {
      if ((rec.user.residentCode ?? '').toUpperCase() == cleaned) {
        matched = rec.user;
        break;
      }
    }
    if (matched == null) {
      return AuthOutcome.invalidCredentials(
        'No resident registration found for Resident Code "$cleaned".',
      );
    }
    final society = _societies[matched.societyId];
    if (society == null) {
      return AuthOutcome.invalidCredentials(
        'Associated building could not be found.',
      );
    }
    switch (matched.approvalStatus) {
      case ApprovalStatus.pending:
        return AuthOutcome.pendingApproval(matched, society);
      case ApprovalStatus.rejected:
        return AuthOutcome.rejected(
          'Your resident registration request for ${society.name} (${society.id}) was rejected.',
          user: matched,
          society: society,
        );
      case ApprovalStatus.approved:
        return AuthOutcome.authenticated(matched, society);
    }
  }

  UserModel _requireBuildingAdminActor(String? actorUserId) {
    final actor = _requireCommitteeActor(
      actorUserId,
      requireManageCommittee: true,
    );
    final society = _societies[actor.societyId];
    if (!actor.isSocietyAdmin ||
        society == null ||
        society.buildingAdminId != actor.id) {
      throw const SocietyAccessException(
        'Access denied. Only the Building Admin can perform this action.',
      );
    }
    return actor;
  }

  // -------------------- RBAC & ISOLATION GUARDS --------------------

  UserModel _requireApprovedActor(String? actorUserId) {
    if (actorUserId == null) {
      throw const SocietyAccessException('Authentication required.');
    }
    final record = _users[actorUserId];
    if (record == null) {
      throw const SocietyAccessException('Authenticated user not found.');
    }
    final user = record.user;
    if (user.approvalStatus != ApprovalStatus.approved) {
      throw const SocietyAccessException(
        'Account is not approved to access society resources.',
      );
    }
    if (!_societies.containsKey(user.societyId) ||
        !_buckets.containsKey(user.societyId)) {
      throw const SocietyAccessException('Assigned society does not exist.');
    }
    return user;
  }

  UserModel _requireCommitteeActor(
    String? actorUserId, {
    bool requireVerifyResidents = false,
    bool requireManageCommittee = false,
  }) {
    final actor = _requireApprovedActor(actorUserId);
    if (actor.role != UserRole.committee) {
      throw const SocietyAccessException(
        'Access denied. Committee authorization required.',
      );
    }
    if (requireVerifyResidents && !actor.canVerifyResidents) {
      throw const SocietyAccessException(
        'Access denied. You do not have permission to verify residents.',
      );
    }
    if (requireManageCommittee && !actor.canManageCommittee) {
      throw const SocietyAccessException(
        'Access denied. Committee administrator permission required.',
      );
    }
    return actor;
  }

  UserModel _requireBuildingAdminActor(String? actorUserId) {
    final actor = _requireCommitteeActor(
      actorUserId,
      requireManageCommittee: true,
    );
    final society = _societies[actor.societyId]!;
    if (!actor.isSocietyAdmin || society.buildingAdminId != actor.id) {
      throw const SocietyAccessException(
        'Access denied. Only the Building Admin can perform this action.',
      );
    }
    return actor;
  }

  SocietyModel? getSocietyForActor(String? actorUserId) {
    if (actorUserId == null) return null;
    final rec = _users[actorUserId];
    if (rec == null) return null;
    return _societies[rec.user.societyId];
  }

  UserModel? refreshUser(String? userId) {
    if (userId == null) return null;
    return _users[userId]?.user;
  }

  // -------------------- RESIDENT VERIFICATION & COMMITTEE MANAGEMENT --------------------

  List<UserModel> getResidentsForSociety(String? actorUserId) {
    final actor = _requireCommitteeActor(actorUserId);
    return _users.values
        .map((r) => r.user)
        .where((u) =>
            u.societyId == actor.societyId &&
            u.role == UserRole.resident &&
            !u.isCommitteeApplicant)
        .toList()
      ..sort((a, b) => a.approvalStatus.index.compareTo(b.approvalStatus.index));
  }

  int getPendingResidentsCount(String? actorUserId) {
    if (actorUserId == null) return 0;
    final rec = _users[actorUserId];
    if (rec == null ||
        rec.user.role != UserRole.committee ||
        !rec.user.isApproved) {
      return 0;
    }
    return _users.values
        .where((r) =>
            r.user.societyId == rec.user.societyId &&
            r.user.role == UserRole.resident &&
            !r.user.isCommitteeApplicant &&
            r.user.approvalStatus == ApprovalStatus.pending)
        .length;
  }

  List<UserModel> getCommitteeApplicantsForSociety(String? actorUserId) {
    final actor = _requireCommitteeActor(actorUserId);
    return _users.values
        .map((r) => r.user)
        .where((u) =>
            u.societyId == actor.societyId &&
            u.isCommitteeApplicant &&
            u.approvalStatus == ApprovalStatus.pending)
        .toList();
  }

  int getPendingCommitteeCount(String? actorUserId) {
    if (actorUserId == null) return 0;
    final rec = _users[actorUserId];
    if (rec == null ||
        rec.user.role != UserRole.committee ||
        !rec.user.isApproved) {
      return 0;
    }
    return _users.values
        .where((r) =>
            r.user.societyId == rec.user.societyId &&
            r.user.isCommitteeApplicant &&
            r.user.approvalStatus == ApprovalStatus.pending)
        .length;
  }

  UserModel reviewCommitteeApplicant({
    required String? actorUserId,
    required String targetUserId,
    required bool approve,
    String? assignedDesignation,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) {
    final actor = _requireCommitteeActor(
      actorUserId,
      requireManageCommittee: true,
    );
    final targetRecord = _users[targetUserId];
    if (targetRecord == null) {
      throw const SocietyAccessException('Applicant record not found.');
    }
    final target = targetRecord.user;
    if (target.societyId != actor.societyId) {
      throw const SocietyAccessException(
        'Cross-society access denied.',
      );
    }
    if (!target.isCommitteeApplicant) {
      throw const SocietyAccessException(
        'Target user is not a pending committee applicant.',
      );
    }

    final updated = approve
        ? target.copyWith(
            role: UserRole.committee,
            approvalStatus: ApprovalStatus.approved,
            designation: (assignedDesignation != null &&
                    assignedDesignation.trim().isNotEmpty)
                ? assignedDesignation.trim()
                : (target.requestedPosition ?? 'Committee Member'),
            clearRequestedPosition: true,
            isSocietyAdmin: canManageCommittee,
            canVerifyResidents: canVerifyResidents,
            canManageCommittee: canManageCommittee,
          )
        : target.copyWith(
            approvalStatus: ApprovalStatus.rejected,
          );
    _users[targetUserId] = targetRecord.copyWith(user: updated);
    return updated;
  }

  String regenerateCommitteeInviteCode(String? actorUserId) {
    final actor = _requireBuildingAdminActor(actorUserId);
    final society = _societies[actor.societyId]!;
    final nextCode = generateCommitteeInviteCode(society.id);
    _societies[society.id] = society.copyWith(committeeInviteCode: nextCode);
    return nextCode;
  }

  UserModel reviewResident({
    required String? actorUserId,
    required String targetUserId,
    required bool approve,
  }) {
    final actor = _requireCommitteeActor(
      actorUserId,
      requireVerifyResidents: true,
    );
    final targetRecord = _users[targetUserId];
    if (targetRecord == null) {
      throw const SocietyAccessException('Resident record not found.');
    }
    final target = targetRecord.user;
    if (target.societyId != actor.societyId) {
      throw const SocietyAccessException(
        'Cross-society access denied. You can only review residents in your own society.',
      );
    }
    if (target.role != UserRole.resident) {
      throw const SocietyAccessException(
        'Only resident registrations can be verified here.',
      );
    }
    if (target.approvalStatus != ApprovalStatus.pending) {
      throw SocietyAccessException(
        'This resident request has already been processed as ${target.approvalStatus.label}.',
      );
    }

    final updated = target.copyWith(
      approvalStatus:
          approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
    );
    _users[targetUserId] = targetRecord.copyWith(user: updated);
    return updated;
  }

  UserModel reviewCommitteeMember({
    required String? actorUserId,
    required String targetMemberId,
    required bool approve,
  }) {
    final actor = _requireBuildingAdminActor(actorUserId);
    if (targetMemberId == actor.id) {
      throw const SocietyAccessException(
        'You cannot modify your own role or approval status.',
      );
    }
    final targetRecord = _users[targetMemberId];
    if (targetRecord == null) {
      throw const SocietyAccessException('Committee member record not found.');
    }
    final target = targetRecord.user;
    if (target.societyId != actor.societyId) {
      throw const SocietyAccessException(
        'Cross-society access denied.',
      );
    }

    if (target.role != UserRole.committee) {
      throw const SocietyAccessException(
        'Only committee member requests can be reviewed here.',
      );
    }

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
    _users[targetMemberId] = targetRecord.copyWith(user: updated);
    return updated;
  }

  UserModel updateCommitteeDesignation({
    required String? actorUserId,
    required String memberId,
    required String designation,
  }) {
    final actor = _requireBuildingAdminActor(actorUserId);
    if (memberId == actor.id) {
      throw const SocietyAccessException(
        'You cannot change the Building Admin designation.',
      );
    }
    final rec = _users[memberId];
    if (rec == null || rec.user.role != UserRole.committee) {
      throw const SocietyAccessException('Committee member not found.');
    }
    final target = rec.user;
    if (target.societyId != actor.societyId) {
      throw const SocietyAccessException('Cross-society access denied.');
    }
    final normDesig = normalizeCommitteeDesignation(designation);
    final updated = target.copyWith(designation: normDesig);
    _users[memberId] = rec.copyWith(user: updated);
    return updated;
  }
  List<UserModel> getCommitteeMembersForSociety(String? actorUserId) {
    final actor = _requireCommitteeActor(actorUserId);
    return _users.values
        .map((r) => r.user)
        .where((u) =>
            u.societyId == actor.societyId && u.role == UserRole.committee)
        .toList();
  }

  UserModel addCommitteeMember({
    required String? actorUserId,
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
    final actor = _requireBuildingAdminActor(actorUserId);
    if (name.trim().isEmpty) {
      throw const SocietyAuthException('Member name is required.');
    }
    if (password.length < 6) {
      throw const SocietyAuthException(
        'Password must be at least 6 characters.',
      );
    }
    final normDesig = normalizeCommitteeDesignation(designation);
    _ensureUniqueCredentials(email, phone);

    final society = _societies[actor.societyId]!;
    final resolvedWing = (wing != null && wing.trim().isNotEmpty)
        ? wing.trim()
        : (society.wings.isNotEmpty ? society.wings.first : 'Main');

    final member = UserModel(
      id: _nextId('usr_com'),
      societyId: actor.societyId,
      name: name.trim(),
      email: _normalizeEmail(email),
      phone: phone.trim(),
      flatNumber: (flatNumber != null && flatNumber.trim().isNotEmpty)
          ? flatNumber.trim().toUpperCase()
          : 'Committee',
      wing: resolvedWing,
      role: UserRole.committee,
      approvalStatus: ApprovalStatus.approved,
      designation: normDesig,

      createdAt: DateTime.now(),

      isSocietyAdmin: false,
      canVerifyResidents: true,
      canManageCommittee: false,
    );

    _insertUserWithPassword(member, password);
    return member;
  }

  UserModel promoteResidentToCommittee({
    required String? actorUserId,
    required String residentId,
    required String designation,
    bool canVerifyResidents = true,
    bool canManageCommittee = false,
  }) {
    final actor = _requireBuildingAdminActor(actorUserId);
    if (residentId == actor.id) {
      throw const SocietyAccessException('You cannot modify your own role.');
    }
    final normDesig = normalizeCommitteeDesignation(designation);
    final rec = _users[residentId];
    if (rec == null) {
      throw const SocietyAccessException('Resident not found.');
    }
    final target = rec.user;
    if (target.societyId != actor.societyId) {
      throw const SocietyAccessException(
        'Cross-society access denied.',
      );
    }
    if (target.approvalStatus != ApprovalStatus.approved) {
      throw const SocietyAccessException(
        'Resident must be approved before being added to the committee.',
      );
    }

    final promoted = target.copyWith(
      role: UserRole.committee,
      designation: normDesig,
      isSocietyAdmin: false,
      canVerifyResidents: true,
      canManageCommittee: false,
    );
    _users[residentId] = rec.copyWith(user: promoted);
    return promoted;
  }

  UserModel updateCommitteePermissions({
    required String? actorUserId,
    required String memberId,
    required bool canVerifyResidents,
    required bool canManageCommittee,
  }) {
    final actor = _requireBuildingAdminActor(actorUserId);
    if (memberId == actor.id) {
      throw const SocietyAccessException(
        'You cannot modify your own role or permissions.',
      );
    }
    final rec = _users[memberId];
    if (rec == null) {
      throw const SocietyAccessException('Committee member not found.');
    }
    final target = rec.user;
    if (target.societyId != actor.societyId ||
        target.role != UserRole.committee) {
      throw const SocietyAccessException('Cross-society access denied.');
    }
    if (target.approvalStatus != ApprovalStatus.approved) {
      throw const SocietyAccessException(
        'Committee member must be approved before updating permissions.',
      );
    }

    final society = _societies[actor.societyId]!;
    final isTargetAdmin = memberId == society.buildingAdminId;
    final updated = target.copyWith(
      canVerifyResidents: canVerifyResidents,
      canManageCommittee: isTargetAdmin,
      isSocietyAdmin: isTargetAdmin,
    );
    _users[memberId] = rec.copyWith(user: updated);
    return updated;
  }

  // -------------------- SOCIETY-ISOLATED DATA ACCESS --------------------

  int getTotalFlats(String? actorUserId) {
    if (actorUserId == null) return 0;
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return 0;
    final bucket = _buckets[rec.user.societyId];
    if (bucket == null) return 0;
    if (bucket.baseFlats > 0) return bucket.baseFlats;
    final flats = _users.values
        .where((r) =>
            r.user.societyId == rec.user.societyId &&
            r.user.isApproved &&
            r.user.flatNumber != 'Office' &&
            r.user.flatNumber != 'Committee')
        .map((r) => r.user.flatNumber)
        .toSet();
    return flats.length;
  }

  int getTotalResidents(String? actorUserId) {
    if (actorUserId == null) return 0;
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return 0;
    final bucket = _buckets[rec.user.societyId];
    if (bucket == null) return 0;
    final extraApproved = _users.values
        .where((r) =>
            r.user.societyId == rec.user.societyId &&
            r.user.role == UserRole.resident &&
            r.user.isApproved &&
            r.user.id != DummyData.demoResident.id)
        .length;
    if (bucket.baseResidents > 0) {
      return bucket.baseResidents + extraApproved;
    }
    return _users.values
        .where((r) =>
            r.user.societyId == rec.user.societyId &&
            r.user.role == UserRole.resident &&
            r.user.isApproved)
        .length;
  }

  double getOpeningBalance(String? actorUserId) {
    if (actorUserId == null) return 0;
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return 0;
    return _buckets[rec.user.societyId]?.openingBalance ?? 0;
  }

  List<AnnouncementModel> getAnnouncements(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.announcements ?? const [],
    );
  }

  List<SocietyDocumentModel> getDocuments(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.documents ?? const [],
    );
  }

  List<AccountTransactionModel> getTransactions(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.transactions ?? const [],
    );
  }

  List<MaintenanceDueModel> getMaintenanceDues(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.maintenanceDues ?? const [],
    );
  }

  List<ComplaintModel> getComplaints(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.complaints ?? const [],
    );
  }

  List<ParkingSlotModel> getParkingSlots(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.parkingSlots ?? const [],
    );
  }

  List<PropertyListingModel> getPropertyListings(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.propertyListings ?? const [],
    );
  }

  List<StaffMemberModel> getStaff(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.staff ?? const [],
    );
  }

  List<DomesticWorkerModel> getDomesticWorkers(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.domesticWorkers ?? const [],
    );
  }

  List<EmergencyContactModel> getEmergencyContacts(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    return List.unmodifiable(
      _buckets[rec.user.societyId]?.emergencyContacts ?? const [],
    );
  }

  List<ChatMessageModel> getChatMessages(String? actorUserId) {
    if (actorUserId == null) return const [];
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return const [];
    final bucket = _buckets[rec.user.societyId];
    if (bucket == null) return const [];
    return List.unmodifiable(
      bucket.chatMessagesByUserId.putIfAbsent(
        rec.user.id,
        () => DummyData.initialAiChat(),
      ),
    );
  }

  // -------------------- SOCIETY-ISOLATED MUTATIONS --------------------

  void addAnnouncement(
    String? actorUserId, {
    required String title,
    required String message,
    required String category,
    required String audience,
    bool isPinned = false,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final item = AnnouncementModel(
      id: 'ann_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      message: message.trim(),
      category: category,
      authorName: actor.name,
      createdAt: DateTime.now(),
      isPinned: isPinned,
      audience: audience,
    );
    bucket.announcements = [item, ...bucket.announcements];
  }

  void updateAnnouncement(String? actorUserId, AnnouncementModel updated) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.announcements = bucket.announcements
        .map((a) => a.id == updated.id ? updated : a)
        .toList();
  }

  void deleteAnnouncement(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.announcements =
        bucket.announcements.where((a) => a.id != id).toList();
  }

  void addDocument(
    String? actorUserId, {
    required String title,
    required DocumentType type,
    required String summary,
    required String content,
    required String fileName,
    required List<String> tags,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final doc = SocietyDocumentModel(
      id: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      type: type,
      summary: summary.trim(),
      content: content.trim(),
      fileName: fileName.trim().isEmpty ? 'document.pdf' : fileName.trim(),
      fileSize: '1.2 MB',
      uploadedBy: actor.name,
      uploadedAt: DateTime.now(),
      tags: tags,
    );
    bucket.documents = [doc, ...bucket.documents];
  }

  void deleteDocument(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.documents = bucket.documents.where((d) => d.id != id).toList();
  }

  void payMaintenanceDue(String? actorUserId, String dueId) {
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final index = bucket.maintenanceDues.indexWhere((d) => d.id == dueId);
    if (index == -1) {
      throw const SocietyAccessException('Maintenance due record not found.');
    }
    final due = bucket.maintenanceDues[index];
    if (actor.role == UserRole.resident && due.flatNumber != actor.flatNumber) {
      throw const SocietyAccessException(
        'Residents can only pay maintenance dues for their own flat.',
      );
    }
    final receipt =
        'RCPT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final updatedDue = due.copyWith(
      isPaid: true,
      paidOn: DateTime.now(),
      receiptNo: receipt,
    );
    bucket.maintenanceDues = [
      ...bucket.maintenanceDues.take(index),
      updatedDue,
      ...bucket.maintenanceDues.skip(index + 1),
    ];
    bucket.transactions = [
      AccountTransactionModel(
        id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Maintenance Paid - ${updatedDue.flatNumber}',
        description:
            '${updatedDue.billingMonth} by ${updatedDue.residentName}',
        category: 'Maintenance',
        amount: updatedDue.amount,
        type: TransactionType.income,
        date: DateTime.now(),
        referenceNo: receipt,
      ),
      ...bucket.transactions,
    ];
  }

  void toggleDueStatus(String? actorUserId, String dueId) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.maintenanceDues = bucket.maintenanceDues.map((d) {
      if (d.id != dueId) return d;
      return d.copyWith(
        isPaid: !d.isPaid,
        paidOn: !d.isPaid ? DateTime.now() : null,
        receiptNo: !d.isPaid
            ? 'RCPT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}'
            : null,
      );
    }).toList();
  }

  void addTransaction(
    String? actorUserId, {
    required String title,
    required String description,
    required String category,
    required double amount,
    required TransactionType type,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final tx = AccountTransactionModel(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      description: description.trim(),
      category: category,
      amount: amount,
      type: type,
      date: DateTime.now(),
      referenceNo:
          'REF-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
    );
    bucket.transactions = [tx, ...bucket.transactions];
  }

  void addComplaint(
    String? actorUserId, {
    required String title,
    required String description,
    required ComplaintCategory category,
    required ComplaintPriority priority,
  }) {
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final nextNum = 1043 + bucket.complaints.length;
    final now = DateTime.now();
    final complaint = ComplaintModel(
      id: 'CMP-$nextNum',
      title: title.trim(),
      description: description.trim(),
      category: category,
      priority: priority,
      status: ComplaintStatus.pending,
      flatNumber: actor.flatNumber,
      residentName: actor.name,
      createdAt: now,
      updatedAt: now,
    );
    bucket.complaints = [complaint, ...bucket.complaints];
  }

  void updateComplaint(
    String? actorUserId, {
    required String id,
    ComplaintStatus? status,
    ComplaintPriority? priority,
    ComplaintCategory? category,
    String? assignedTo,
    String? committeeRemark,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.complaints = bucket.complaints.map((c) {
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
  }

  void allocateParkingSlot(
    String? actorUserId, {
    required String slotId,
    required ParkingStatus status,
    String? flatNumber,
    String? ownerName,
    String? vehicleNumber,
    String? vehicleModel,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.parkingSlots = bucket.parkingSlots.map((slot) {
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
  }

  void addParkingSlot(
    String? actorUserId, {
    required String slotCode,
    required String level,
    required VehicleType vehicleType,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final slot = ParkingSlotModel(
      id: 'pk_${DateTime.now().millisecondsSinceEpoch}',
      slotCode: slotCode.trim().toUpperCase(),
      level: level.trim(),
      vehicleType: vehicleType,
      status: ParkingStatus.vacant,
    );
    bucket.parkingSlots = [...bucket.parkingSlots, slot];
  }

  void addPropertyListing(
    String? actorUserId, {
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
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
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
      ownerName: actor.name,
      contactPhone: actor.phone,
      description: description.trim(),
      isApproved: actor.role == UserRole.committee,
      isAvailable: true,
      postedAt: DateTime.now(),
    );
    bucket.propertyListings = [listing, ...bucket.propertyListings];
  }

  void togglePropertyApproval(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.propertyListings = bucket.propertyListings
        .map((p) => p.id == id ? p.copyWith(isApproved: !p.isApproved) : p)
        .toList();
  }

  void togglePropertyAvailability(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.propertyListings = bucket.propertyListings
        .map((p) => p.id == id ? p.copyWith(isAvailable: !p.isAvailable) : p)
        .toList();
  }

  void deletePropertyListing(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.propertyListings =
        bucket.propertyListings.where((p) => p.id != id).toList();
  }

  void addStaffMember(
    String? actorUserId, {
    required String name,
    required StaffRole role,
    required String shift,
    required String gateOrZone,
    required String phone,
  }) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final member = StaffMemberModel(
      id: 'stf_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      role: role,
      shift: shift.trim(),
      gateOrZone: gateOrZone.trim(),
      phone: phone.trim(),
      isOnDuty: true,
      employeeCode: 'STF-${100 + bucket.staff.length}',
      joinedDate: DateTime.now(),
    );
    bucket.staff = [member, ...bucket.staff];
  }

  void toggleStaffDuty(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.staff = bucket.staff
        .map((s) => s.id == id ? s.copyWith(isOnDuty: !s.isOnDuty) : s)
        .toList();
  }

  void removeStaffMember(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.staff = bucket.staff.where((s) => s.id != id).toList();
  }

  void registerDomesticWorker(
    String? actorUserId, {
    required String name,
    required String serviceType,
    required String phone,
    required String shiftTiming,
    required String idProofType,
    List<String>? flats,
  }) {
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final worker = DomesticWorkerModel(
      id: 'dw_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      serviceType: serviceType,
      phone: phone.trim(),
      assignedFlats: flats ?? [actor.flatNumber],
      passId: 'PASS-DW-${140 + bucket.domesticWorkers.length}',
      shiftTiming: shiftTiming.trim(),
      isVerified: actor.role == UserRole.committee,
      isInsidePremises: false,
      idProofType: idProofType,
      logs: const [],
    );
    bucket.domesticWorkers = [worker, ...bucket.domesticWorkers];
  }

  void toggleWorkerVerification(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.domesticWorkers = bucket.domesticWorkers
        .map((w) => w.id == id ? w.copyWith(isVerified: !w.isVerified) : w)
        .toList();
  }

  void toggleWorkerCheckInOut(String? actorUserId, String id) {
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.domesticWorkers = bucket.domesticWorkers.map((w) {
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
  }

  void removeDomesticWorker(String? actorUserId, String id) {
    final actor = _requireCommitteeActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.domesticWorkers =
        bucket.domesticWorkers.where((w) => w.id != id).toList();
  }

  void sendAiChatMessage(
    String? actorUserId,
    String text, {
    AppLanguage language = AppLanguage.english,
    required double pendingMaintenanceTotal,
  }) {
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final existing = bucket.chatMessagesByUserId.putIfAbsent(
      actor.id,
      () => DummyData.initialAiChat(),
    );

    final openCount = bucket.complaints
        .where((c) => c.status != ComplaintStatus.resolved)
        .length;

    final userMsg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}_u',
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    final reply = AiService.generateAssistantReply(
      trimmed,
      language: language,
      residentName: actor.name.split(' ').first,
      flatNumber: actor.flatNumber,
      pendingMaintenanceTotal: pendingMaintenanceTotal,
      openComplaintsCount: openCount,
      complaints: bucket.complaints,
    );

    final botMsg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}_b',
      text: reply.text,
      isUser: false,
      timestamp: DateTime.now(),
      suggestedActionLabel: reply.suggestedActionLabel,
      suggestedRouteKey: reply.suggestedRouteKey,
    );

    bucket.chatMessagesByUserId[actor.id] = [...existing, userMsg, botMsg];
  }

  void updateInitialChatGreeting(String? actorUserId, String greeting) {
    if (actorUserId == null) return;
    final rec = _users[actorUserId];
    if (rec == null || !rec.user.isApproved) return;
    final bucket = _buckets[rec.user.societyId];
    if (bucket == null) return;
    final msgs = bucket.chatMessagesByUserId[rec.user.id];
    if (msgs != null && msgs.length == 1 && !msgs.first.isUser) {
      bucket.chatMessagesByUserId[rec.user.id] = [
        ChatMessageModel(
          id: msgs.first.id,
          text: greeting,
          isUser: false,
          timestamp: msgs.first.timestamp,
        ),
      ];
    }
  }

  void clearAiChat(String? actorUserId) {
    final actor = _requireApprovedActor(actorUserId);
    final bucket = _buckets[actor.societyId]!;
    bucket.chatMessagesByUserId[actor.id] = DummyData.initialAiChat();
  }
}
