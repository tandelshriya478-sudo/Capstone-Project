import '../core/constants/app_constants.dart';
import '../models/account_model.dart';
import '../models/announcement_model.dart';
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

/// Maps FastAPI JSON responses into existing Flutter domain models.
class RemoteMappers {
  RemoteMappers._();

  static DateTime _dt(dynamic raw) {
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();
  }

  static SocietyModel parseSociety(Map<String, dynamic> j) => SocietyModel(
        id: j['id'].toString(),
        name: j['name'].toString(),
        address: j['address']?.toString(),
        buildingCount: (j['buildingCount'] as num?)?.toInt(),
        wings: (j['wings'] as List?)?.map((e) => e.toString()).toList() ??
            SocietyModel.generateWings((j['buildingCount'] as num?)?.toInt()),

        buildingAdminId:
            (j['buildingAdminId'] ?? j['createdByUserId'])?.toString() ?? '',

        committeeInviteCode: j['committeeInviteCode']?.toString() ?? '',
        createdByUserId: j['createdByUserId']?.toString() ?? '',
        createdAt: _dt(j['createdAt']),
      );

  static UserModel parseUser(Map<String, dynamic> j) => UserModel.fromJson(j);

  static AnnouncementModel parseAnnouncement(Map<String, dynamic> j) =>
      AnnouncementModel(
        id: j['id'].toString(),
        title: j['title'].toString(),
        message: j['message'].toString(),
        category: j['category']?.toString() ?? 'General',
        authorName: j['authorName']?.toString() ?? 'Committee',
        createdAt: _dt(j['createdAt']),
        isPinned: (j['isPinned'] as bool?) ?? false,
        audience: j['audience']?.toString() ?? 'All Residents',
      );

  static ComplaintModel parseComplaint(Map<String, dynamic> j) => ComplaintModel(
        id: j['id'].toString(),
        title: j['title'].toString(),
        description: j['description'].toString(),
        category: ComplaintCategory.values.firstWhere(
          (c) => c.name == j['category']?.toString(),
          orElse: () => ComplaintCategory.housekeeping,
        ),
        priority: ComplaintPriority.values.firstWhere(
          (p) => p.name == j['priority']?.toString(),
          orElse: () => ComplaintPriority.medium,
        ),
        status: ComplaintStatus.values.firstWhere(
          (s) => s.name == j['status']?.toString(),
          orElse: () => ComplaintStatus.pending,
        ),
        flatNumber: j['flatNumber']?.toString() ?? '',
        residentName: j['residentName']?.toString() ?? '',
        createdAt: _dt(j['createdAt']),
        updatedAt: _dt(j['updatedAt']),
        assignedTo: j['assignedTo']?.toString(),
        committeeRemark: j['committeeRemark']?.toString(),
      );

  static SocietyDocumentModel parseDocument(Map<String, dynamic> j) =>
      SocietyDocumentModel(
        id: j['id'].toString(),
        title: j['title'].toString(),
        type: DocumentType.values.firstWhere(
          (t) => t.name == j['type']?.toString(),
          orElse: () => DocumentType.circular,
        ),
        summary: j['summary'].toString(),
        content: j['content'].toString(),
        fileName: j['fileName']?.toString() ?? 'document.pdf',
        fileSize: j['fileSize']?.toString() ?? '1.0 MB',
        uploadedBy: j['uploadedBy']?.toString() ?? 'Committee',
        uploadedAt: _dt(j['uploadedAt']),
        tags: (j['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );

  static MaintenanceDueModel parseMaintenanceDue(Map<String, dynamic> j) =>
      MaintenanceDueModel(
        id: j['id'].toString(),
        flatNumber: j['flatNumber'].toString(),
        residentName: j['residentName'].toString(),
        billingMonth: j['billingMonth'].toString(),
        amount: (j['amount'] as num).toDouble(),
        dueDate: _dt(j['dueDate']),
        isPaid: (j['isPaid'] as bool?) ?? false,
        paidOn: j['paidOn'] != null ? _dt(j['paidOn']) : null,
        receiptNo: j['receiptNo']?.toString(),
      );

  static AccountTransactionModel parseTransaction(Map<String, dynamic> j) =>
      AccountTransactionModel(
        id: j['id'].toString(),
        title: j['title'].toString(),
        description: j['description'].toString(),
        category: j['category']?.toString() ?? 'Maintenance',
        amount: (j['amount'] as num).toDouble(),
        type: TransactionType.values.firstWhere(
          (t) => t.name == j['type']?.toString(),
          orElse: () => TransactionType.income,
        ),
        date: _dt(j['date']),
        referenceNo: j['referenceNo']?.toString(),
      );

  static ParkingSlotModel parseParkingSlot(Map<String, dynamic> j) =>
      ParkingSlotModel(
        id: j['id'].toString(),
        slotCode: j['slotCode'].toString(),
        level: j['level'].toString(),
        vehicleType: VehicleType.values.firstWhere(
          (v) => v.name == j['vehicleType']?.toString(),
          orElse: () => VehicleType.fourWheeler,
        ),
        status: ParkingStatus.values.firstWhere(
          (s) => s.name == j['status']?.toString(),
          orElse: () => ParkingStatus.vacant,
        ),
        allocatedFlat: j['allocatedFlat']?.toString(),
        ownerName: j['ownerName']?.toString(),
        vehicleNumber: j['vehicleNumber']?.toString(),
        vehicleModel: j['vehicleModel']?.toString(),
      );

  static PropertyListingModel parseProperty(Map<String, dynamic> j) =>
      PropertyListingModel(
        id: j['id'].toString(),
        flatNumber: j['flatNumber'].toString(),
        wing: j['wing'].toString(),
        title: j['title'].toString(),
        type: ListingType.values.firstWhere(
          (t) => t.name == j['type']?.toString(),
          orElse: () => ListingType.rent,
        ),
        bhk: j['bhk'].toString(),
        areaSqFt: (j['areaSqFt'] as num).toInt(),
        priceDisplay: j['priceDisplay'].toString(),
        furnishing: j['furnishing'].toString(),
        ownerName: j['ownerName'].toString(),
        contactPhone: j['contactPhone'].toString(),
        description: j['description'].toString(),
        isApproved: (j['isApproved'] as bool?) ?? true,
        isAvailable: (j['isAvailable'] as bool?) ?? true,
        postedAt: _dt(j['postedAt']),
      );

  static StaffMemberModel parseStaff(Map<String, dynamic> j) => StaffMemberModel(
        id: j['id'].toString(),
        name: j['name'].toString(),
        role: StaffRole.values.firstWhere(
          (r) => r.name == j['role']?.toString(),
          orElse: () => StaffRole.securityGuard,
        ),
        shift: j['shift'].toString(),
        gateOrZone: j['gateOrZone'].toString(),
        phone: j['phone'].toString(),
        isOnDuty: (j['isOnDuty'] as bool?) ?? true,
        employeeCode: j['employeeCode'].toString(),
        joinedDate: _dt(j['joinedDate']),
      );

  static DomesticWorkerModel parseWorker(Map<String, dynamic> j) =>
      DomesticWorkerModel(
        id: j['id'].toString(),
        name: j['name'].toString(),
        serviceType: j['serviceType'].toString(),
        phone: j['phone'].toString(),
        assignedFlats:
            (j['assignedFlats'] as List?)?.map((e) => e.toString()).toList() ??
                const [],
        passId: j['passId'].toString(),
        shiftTiming: j['shiftTiming'].toString(),
        isVerified: (j['isVerified'] as bool?) ?? false,
        isInsidePremises: (j['isInsidePremises'] as bool?) ?? false,
        idProofType: j['idProofType']?.toString() ?? 'Aadhaar Verified',
        logs: ((j['logs'] as List?) ?? const [])
            .map((l) => (l as Map).cast<String, dynamic>())
            .map(
              (l) => WorkerAttendanceLog(
                timestampLabel: l['timestampLabel']?.toString() ?? '',
                gate: l['gate']?.toString() ?? 'Main Gate',
                isEntry: (l['isEntry'] as bool?) ?? true,
              ),
            )
            .toList(),
      );

  static EmergencyContactModel parseEmergencyContact(Map<String, dynamic> j) =>
      EmergencyContactModel(
        id: j['id'].toString(),
        title: j['title'].toString(),
        subtitle: j['subtitle'].toString(),
        phone: j['phone'].toString(),
        category: j['category'].toString(),
        isAvailable24x7: (j['isAvailable24x7'] as bool?) ?? true,
      );

  static SupportIssueModel parseSupportIssue(Map<String, dynamic> j) =>
      SupportIssueModel(
        id: j['id'].toString(),
        societyId: j['societyId']?.toString() ?? '',
        userId: j['userId']?.toString() ?? '',
        userName: j['userName']?.toString() ?? '',
        flatNumber: j['flatNumber']?.toString() ?? '',
        category: j['category']?.toString() ?? 'General',
        subject: j['subject']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        priority: j['priority']?.toString() ?? 'medium',
        status: SupportIssueStatus.fromWire(j['status']?.toString()),
        resolutionNote: j['resolutionNote']?.toString(),
        resolvedById: j['resolvedById']?.toString(),
        createdAt: _dt(j['createdAt']),
        updatedAt: _dt(j['updatedAt']),
        resolvedAt:
            j['resolvedAt'] != null ? DateTime.tryParse(j['resolvedAt'].toString()) : null,
      );

  static VoiceMessageModel parseVoiceMessage(Map<String, dynamic> j) =>
      VoiceMessageModel(
        id: j['id'].toString(),
        societyId: j['societyId']?.toString() ?? '',
        senderId: j['senderId']?.toString() ?? '',
        senderName: j['senderName']?.toString() ?? '',
        senderRole: j['senderRole']?.toString() ?? 'resident',
        flatNumber: j['flatNumber']?.toString() ?? '',
        roomId: j['roomId']?.toString() ?? 'general',
        recipientScope: j['recipientScope']?.toString() ?? 'society',
        title: j['title']?.toString() ?? 'Voice Note',
        transcript: j['transcript']?.toString() ?? '',
        audioBase64: j['audioBase64']?.toString(),
        audioUrl: j['audioUrl']?.toString(),
        mimeType: j['mimeType']?.toString() ?? 'audio/m4a',
        durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
        createdAt: _dt(j['createdAt']),
      );
}
