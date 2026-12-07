import '../core/constants/app_constants.dart';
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

class DummyData {
  DummyData._();

  static final SocietyModel demoSociety = SocietyModel(
    id: AppConstants.defaultSocietyId,
    name: AppConstants.societyName,
    address: AppConstants.societyAddress,
    buildingCount: 3,
    wings: const ['Wing A', 'Wing B', 'Wing C'],
    buildingAdminId: 'usr_com_01',
    committeeInviteCode: AppConstants.defaultCommitteeInviteCode,
    createdByUserId: 'usr_com_01',
    createdAt: DateTime(2021, 1, 15),
  );

  static const UserModel demoResident = UserModel(
    id: 'usr_res_01',
    societyId: AppConstants.defaultSocietyId,
    name: 'Aarav Sharma',
    email: 'aarav.sharma@azureheights.in',
    phone: '+91 98204 51234',
    flatNumber: 'A-402',
    wing: 'Wing A',
    role: UserRole.resident,
    approvalStatus: ApprovalStatus.approved,
    residentCode: 'RES-AHCHS001-A402',
    ownershipStatus: OwnershipStatus.owner,
    residentCode: 'RES-AHCHS001-A402',
  );

  static const UserModel demoCommittee = UserModel(
    id: 'usr_com_01',
    societyId: AppConstants.defaultSocietyId,
    name: 'Priya Deshmukh',
    email: 'priya.committee@azureheights.in',
    phone: '+91 98201 77410',
    flatNumber: 'B-901',
    wing: 'Wing B',
    role: UserRole.committee,
    approvalStatus: ApprovalStatus.approved,
    designation: 'Secretary',
    isSocietyAdmin: true,
    canVerifyResidents: true,
    canManageCommittee: true,
  );

  static const UserModel demoPendingResident = UserModel(
    id: 'usr_res_pending_01',
    societyId: AppConstants.defaultSocietyId,
    name: 'Karan Malhotra',
    email: 'karan.malhotra@azureheights.in',
    phone: '+91 98205 11223',
    flatNumber: 'C-604',
    wing: 'Wing C',
    role: UserRole.resident,
    approvalStatus: ApprovalStatus.pending,
    residentCode: 'RES-AHCHS001-C604',
  );

  static const int totalFlats = 160;
  static const int totalResidents = 486;

  static List<AnnouncementModel> initialAnnouncements() {
    final now = DateTime.now();
    return [
      AnnouncementModel(
        id: 'ann_1',
        title: 'Annual General Meeting (AGM) Notice - 2026',
        message:
            'The Annual General Meeting for FY 2025-26 will be held on Sunday, 20th December at 10:30 AM in the Society Clubhouse. Key agenda items include Solar Rooftop Phase-2 approval, audit report sign-off, and EV charging tariffs.',
        category: 'Meeting',
        authorName: 'Priya Deshmukh (Secretary)',
        createdAt: now.subtract(const Duration(hours: 3)),
        isPinned: true,
        audience: 'All Residents',
      ),
      AnnouncementModel(
        id: 'ann_2',
        title: 'Overhead Water Tank Cleaning Schedule',
        message:
            'Periodic sanitization of Wing A & Wing B overhead tanks is scheduled for Tuesday between 11:00 AM and 3:00 PM. Residents are requested to store sufficient water in advance.',
        category: 'Maintenance',
        authorName: 'Rajesh Kulkarni (Treasurer)',
        createdAt: now.subtract(const Duration(days: 1)),
        isPinned: true,
        audience: 'Wing A & B',
      ),
      AnnouncementModel(
        id: 'ann_3',
        title: 'Winter Cultural & Food Fest Registrations Open',
        message:
            'Join your neighbors for the Annual Winter Cultural Night on 27th December at the Central Lawn. Stall bookings and kid performance registrations close on 18th December.',
        category: 'Event',
        authorName: 'Cultural Committee',
        createdAt: now.subtract(const Duration(days: 3)),
        isPinned: false,
        audience: 'All Residents',
      ),
      AnnouncementModel(
        id: 'ann_4',
        title: 'RFID Boom Barrier Activation at Main Gate',
        message:
            'All 4-wheelers must affix the new Society RFID windshield sticker by 15th December. Unregistered vehicles will be directed to the visitor lane.',
        category: 'Security',
        authorName: 'Security Sub-Committee',
        createdAt: now.subtract(const Duration(days: 5)),
        isPinned: false,
        audience: 'Vehicle Owners',
      ),
    ];
  }

  static List<SocietyDocumentModel> initialDocuments() {
    final now = DateTime.now();
    return [
      SocietyDocumentModel(
        id: 'doc_1',
        title: 'MOM - Managing Committee Meeting (Nov 2026)',
        type: DocumentType.mom,
        summary:
            'Approved CCTV upgrade for basement P2, finalized monsoon waterproofing vendor, and reviewed overdue maintenance recovery plan.',
        content:
            'Minutes of Managing Committee Meeting held on 24th November 2026 at 7:00 PM.\n\n1. CCTV Upgrade: Approved installation of 12 night-vision IP cameras across Basement P1 and P2.\n2. Waterproofing: Selected Apex BuildCare quotation of Rs. 2,40,000 with 5-year warranty.\n3. EV Charging Policy: Standardized metered tariff at Rs. 9.50/kWh for basement EV bays.\n4. Parking Rules: Visitors permitted only in Zone V1-V10 with gate OTP verification.',
        fileName: 'MOM_Committee_Nov_2026.pdf',
        fileSize: '1.4 MB',
        uploadedBy: 'Priya Deshmukh',
        uploadedAt: now.subtract(const Duration(days: 6)),
        tags: ['CCTV', 'waterproofing', 'EV charging', 'parking', 'basement'],
      ),
      SocietyDocumentModel(
        id: 'doc_2',
        title: 'AGM Audited Financial Statement & Agenda 2026',
        type: DocumentType.agm,
        summary:
            'Complete FY 2025-26 balance sheet, sinking fund reserves, solar rooftop ROI proposal, and AGM voting resolutions.',
        content:
            'Annual General Meeting Pack 2026 - Azure Heights CHS.\n\nFinancial Highlights:\n- Total Maintenance Collected: Rs. 68,40,000\n- Sinking Fund Reserve: Rs. 42,15,000\n- Solar Rooftop Savings: 34% reduction in common area electricity bills.\n\nResolutions for Voting:\n- Resolution 1: Approve Phase-2 40kW Solar Array.\n- Resolution 2: Appoint M/s Deshpande & Associates as Statutory Auditor.',
        fileName: 'AGM_Pack_FY2025_26.pdf',
        fileSize: '3.2 MB',
        uploadedBy: 'Rajesh Kulkarni',
        uploadedAt: now.subtract(const Duration(days: 10)),
        tags: ['AGM', 'audit', 'balance sheet', 'solar', 'sinking fund', 'tax'],
      ),
      SocietyDocumentModel(
        id: 'doc_3',
        title: 'Invitation Letter - Winter Cultural & Food Fest',
        type: DocumentType.eventLetter,
        summary:
            'Official invitation letter for all residents with event schedule, talent show guidelines, and food stall allocation form.',
        content:
            'Dear Azure Heights Residents,\n\nWe warmly invite you and your family to the Winter Cultural & Food Fest 2026 on Sunday, 27th December from 5:30 PM onwards at the Central Lawn.\n\nHighlights:\n- Kids Dance & Music Showcase (6:00 PM)\n- Community Dinner & Resident Stalls (7:30 PM)\n- Lucky Draw & Best Decorated Balcony Awards (9:00 PM)',
        fileName: 'Event_Winter_Fest_2026.pdf',
        fileSize: '820 KB',
        uploadedBy: 'Cultural Committee',
        uploadedAt: now.subtract(const Duration(days: 4)),
        tags: ['event', 'cultural', 'dinner', 'winter fest', 'balcony'],
      ),
      SocietyDocumentModel(
        id: 'doc_4',
        title: 'MOM - Emergency Fire & Lift Safety Drill',
        type: DocumentType.mom,
        summary:
            'Action items from quarterly fire safety audit, lift ARD battery replacement, and emergency evacuation assembly zones.',
        content:
            'Minutes of Fire & Safety Review Meeting.\n\n1. All 8 passenger lifts passed ARD (Automatic Rescue Device) load testing.\n2. Fire hydrant pressure gauge replaced in Wing C.\n3. Assembly point marked near Main Lawn Gate 2.\n4. Domestic workers and security staff completed fire extinguisher training.',
        fileName: 'MOM_Fire_Lift_Safety_2026.pdf',
        fileSize: '1.1 MB',
        uploadedBy: 'Vikram Nair',
        uploadedAt: now.subtract(const Duration(days: 18)),
        tags: ['fire', 'lift', 'safety', 'evacuation', 'emergency'],
      ),
      SocietyDocumentModel(
        id: 'doc_5',
        title: 'Circular - Domestic Staff Gate Pass & Police Verification',
        type: DocumentType.circular,
        summary:
            'Mandatory biometric/QR pass rules for maids, cooks, drivers, and nannies entering society premises.',
        content:
            'Society Security Circular.\n\nEvery domestic worker must hold a verified QR Gate Pass issued by the society office. Residents can submit worker registration requests directly via the Domestic Worker module in SocietyAI along with Aadhaar details.',
        fileName: 'Circular_Domestic_Staff_Policy.pdf',
        fileSize: '640 KB',
        uploadedBy: 'Security Sub-Committee',
        uploadedAt: now.subtract(const Duration(days: 22)),
        tags: ['domestic worker', 'maid', 'gate pass', 'police verification', 'QR'],
      ),
    ];
  }

  static List<AccountTransactionModel> initialTransactions() {
    final now = DateTime.now();
    return [
      AccountTransactionModel(
        id: 'tx_1',
        title: 'Monthly Maintenance Collection (Nov)',
        description: 'Collected from 148/160 flats via online & cheque',
        category: 'Maintenance',
        amount: 592000,
        type: TransactionType.income,
        date: now.subtract(const Duration(days: 2)),
        referenceNo: 'COL-2026-11',
      ),
      AccountTransactionModel(
        id: 'tx_2',
        title: 'Clubhouse & Lawn Booking Fee',
        description: 'Private birthday event reservation - Flat C-704',
        category: 'Amenities',
        amount: 12000,
        type: TransactionType.income,
        date: now.subtract(const Duration(days: 5)),
        referenceNo: 'AMN-8842',
      ),
      AccountTransactionModel(
        id: 'tx_3',
        title: 'Security Agency Monthly Retainer',
        description: 'ShieldGuard Security Services (14 Guards + 2 Supervisors)',
        category: 'Security',
        amount: 185000,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 4)),
        referenceNo: 'EXP-SEC-11',
      ),
      AccountTransactionModel(
        id: 'tx_4',
        title: 'Common Area Electricity & Lift Power',
        description: 'MSEDCL billing after solar rooftop net-metering credit',
        category: 'Electricity',
        amount: 74500,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 7)),
        referenceNo: 'MSEDCL-9120',
      ),
      AccountTransactionModel(
        id: 'tx_5',
        title: 'Lift Annual Maintenance (AMC)',
        description: 'Quarterly preventive service for Wing A, B & C lifts',
        category: 'Lift AMC',
        amount: 48000,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 12)),
        referenceNo: 'KONE-AMC-Q4',
      ),
      AccountTransactionModel(
        id: 'tx_6',
        title: 'Housekeeping & Waste Management',
        description: 'CleanSpace Housekeeping (8 staff + consumables)',
        category: 'Housekeeping',
        amount: 82000,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 14)),
        referenceNo: 'HK-2026-11',
      ),
    ];
  }

  static List<MaintenanceDueModel> initialMaintenanceDues() {
    final now = DateTime.now();
    return [
      MaintenanceDueModel(
        id: 'due_1',
        flatNumber: 'A-402',
        residentName: 'Aarav Sharma',
        billingMonth: 'December 2026',
        amount: 4200,
        dueDate: now.add(const Duration(days: 6)),
        isPaid: false,
      ),
      MaintenanceDueModel(
        id: 'due_2',
        flatNumber: 'A-402',
        residentName: 'Aarav Sharma',
        billingMonth: 'November 2026',
        amount: 4200,
        dueDate: now.subtract(const Duration(days: 24)),
        isPaid: true,
        paidOn: now.subtract(const Duration(days: 26)),
        receiptNo: 'RCPT-2026-4402',
      ),
      MaintenanceDueModel(
        id: 'due_3',
        flatNumber: 'B-305',
        residentName: 'Neha Verma',
        billingMonth: 'December 2026',
        amount: 4200,
        dueDate: now.add(const Duration(days: 6)),
        isPaid: false,
      ),
      MaintenanceDueModel(
        id: 'due_4',
        flatNumber: 'C-801',
        residentName: 'Rohan Mehta',
        billingMonth: 'December 2026',
        amount: 4800,
        dueDate: now.add(const Duration(days: 6)),
        isPaid: true,
        paidOn: now.subtract(const Duration(days: 2)),
        receiptNo: 'RCPT-2026-4810',
      ),
      MaintenanceDueModel(
        id: 'due_5',
        flatNumber: 'A-104',
        residentName: 'Siddharth Joshi',
        billingMonth: 'November 2026',
        amount: 4200,
        dueDate: now.subtract(const Duration(days: 24)),
        isPaid: false,
      ),
    ];
  }

  static List<ComplaintModel> initialComplaints() {
    final now = DateTime.now();
    return [
      ComplaintModel(
        id: 'CMP-1042',
        title: 'Water leakage from Wing A shaft near 4th floor',
        description:
            'Continuous water seepage noticed in the Wing A plumbing duct outside A-402 since morning. Needs urgent valve inspection.',
        category: ComplaintCategory.plumbing,
        priority: ComplaintPriority.high,
        status: ComplaintStatus.inProgress,
        flatNumber: 'A-402',
        residentName: 'Aarav Sharma',
        createdAt: now.subtract(const Duration(hours: 6)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        assignedTo: 'Suresh Yadav (Plumber)',
        committeeRemark: 'Plumber inspecting main riser valve today at 4 PM.',
      ),
      ComplaintModel(
        id: 'CMP-1041',
        title: 'Basement P1 Streetlight Flickering near Slot P1-14',
        description:
            'Two LED tube fixtures near pillar 14 in Basement P1 flicker continuously at night, causing poor visibility.',
        category: ComplaintCategory.electrical,
        priority: ComplaintPriority.medium,
        status: ComplaintStatus.pending,
        flatNumber: 'B-503',
        residentName: 'Kavita Iyer',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      ComplaintModel(
        id: 'CMP-1040',
        title: 'Wing B Service Lift Button Unresponsive on Floor 6',
        description:
            'The call button on Floor 6 does not light up and lift skips the floor during downward travel.',
        category: ComplaintCategory.lift,
        priority: ComplaintPriority.high,
        status: ComplaintStatus.pending,
        flatNumber: 'B-602',
        residentName: 'Manish Kapoor',
        createdAt: now.subtract(const Duration(days: 1, hours: 8)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      ComplaintModel(
        id: 'CMP-1039',
        title: 'Unauthorized Vehicle Parked in Slot A-402',
        description:
            'An unknown hatchback has been parked in my allotted slot P1-A402 since 9 AM without visitor pass.',
        category: ComplaintCategory.parking,
        priority: ComplaintPriority.medium,
        status: ComplaintStatus.resolved,
        flatNumber: 'A-402',
        residentName: 'Aarav Sharma',
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 3)),
        assignedTo: 'Ramesh Pawar (Security)',
        committeeRemark: 'Vehicle owner traced and moved to Visitor V4.',
      ),
      ComplaintModel(
        id: 'CMP-1038',
        title: 'Late Night Renovation Drilling Noise in C-Wing',
        description:
            'Loud drilling continued past 9:30 PM on weekday despite society silence hours guideline.',
        category: ComplaintCategory.noise,
        priority: ComplaintPriority.low,
        status: ComplaintStatus.resolved,
        flatNumber: 'C-204',
        residentName: 'Deepa Nair',
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(days: 5)),
        assignedTo: 'Security Supervisor',
        committeeRemark: 'Warning issued to contractor and flat owner.',
      ),
      ComplaintModel(
        id: 'CMP-1037',
        title: 'Garbage Bin Overflow near Wing C Back Gate',
        description:
            'Wet waste bin was not cleared during morning collection round.',
        category: ComplaintCategory.housekeeping,
        priority: ComplaintPriority.low,
        status: ComplaintStatus.resolved,
        flatNumber: 'C-101',
        residentName: 'Ananya Rao',
        createdAt: now.subtract(const Duration(days: 8)),
        updatedAt: now.subtract(const Duration(days: 8)),
        assignedTo: 'Housekeeping Lead',
        committeeRemark: 'Cleared and sanitized.',
      ),
    ];
  }

  /// Historical monthly trend data for Committee Analytics Charts (Jul - Dec)
  static const List<Map<String, dynamic>> monthlyComplaintTrends = [
    {'month': 'Jul', 'raised': 24, 'resolved': 21},
    {'month': 'Aug', 'raised': 31, 'resolved': 27},
    {'month': 'Sep', 'raised': 28, 'resolved': 26},
    {'month': 'Oct', 'raised': 22, 'resolved': 20},
    {'month': 'Nov', 'raised': 19, 'resolved': 18},
    {'month': 'Dec', 'raised': 15, 'resolved': 11},
  ];

  static List<ParkingSlotModel> initialParkingSlots() {
    return const [
      ParkingSlotModel(
        id: 'pk_1',
        slotCode: 'P1-A402',
        level: 'Basement P1',
        vehicleType: VehicleType.fourWheeler,
        status: ParkingStatus.occupied,
        allocatedFlat: 'A-402',
        ownerName: 'Aarav Sharma',
        vehicleNumber: 'MH 46 CD 4821',
        vehicleModel: 'Hyundai Creta',
      ),
      ParkingSlotModel(
        id: 'pk_2',
        slotCode: 'P1-B901',
        level: 'Basement P1',
        vehicleType: VehicleType.ev,
        status: ParkingStatus.occupied,
        allocatedFlat: 'B-901',
        ownerName: 'Priya Deshmukh',
        vehicleNumber: 'MH 46 EV 9012',
        vehicleModel: 'Tata Nexon EV',
      ),
      ParkingSlotModel(
        id: 'pk_3',
        slotCode: 'P1-C304',
        level: 'Basement P1',
        vehicleType: VehicleType.fourWheeler,
        status: ParkingStatus.occupied,
        allocatedFlat: 'C-304',
        ownerName: 'Vikram Nair',
        vehicleNumber: 'MH 43 AB 7710',
        vehicleModel: 'Honda City',
      ),
      ParkingSlotModel(
        id: 'pk_4',
        slotCode: 'P2-108',
        level: 'Basement P2',
        vehicleType: VehicleType.fourWheeler,
        status: ParkingStatus.vacant,
      ),
      ParkingSlotModel(
        id: 'pk_5',
        slotCode: 'P2-EV04',
        level: 'Basement P2',
        vehicleType: VehicleType.ev,
        status: ParkingStatus.vacant,
      ),
      ParkingSlotModel(
        id: 'pk_6',
        slotCode: 'ST-2W-12',
        level: 'Stilt Wing A',
        vehicleType: VehicleType.twoWheeler,
        status: ParkingStatus.occupied,
        allocatedFlat: 'A-402',
        ownerName: 'Aarav Sharma',
        vehicleNumber: 'MH 46 JK 2219',
        vehicleModel: 'Honda Activa 6G',
      ),
      ParkingSlotModel(
        id: 'pk_7',
        slotCode: 'VIS-01',
        level: 'Main Gate Visitor Zone',
        vehicleType: VehicleType.fourWheeler,
        status: ParkingStatus.visitor,
      ),
      ParkingSlotModel(
        id: 'pk_8',
        slotCode: 'VIS-02',
        level: 'Main Gate Visitor Zone',
        vehicleType: VehicleType.fourWheeler,
        status: ParkingStatus.visitor,
      ),
    ];
  }

  static List<PropertyListingModel> initialPropertyListings() {
    final now = DateTime.now();
    return [
      PropertyListingModel(
        id: 'prop_1',
        flatNumber: 'A-704',
        wing: 'Wing A',
        title: 'Spacious 2 BHK Corner Flat with Park View',
        type: ListingType.sale,
        bhk: '2 BHK',
        areaSqFt: 1180,
        priceDisplay: 'Rs. 1.25 Cr',
        furnishing: 'Semi-Furnished',
        ownerName: 'Devendra Kulkarni',
        contactPhone: '+91 98192 34011',
        description:
            'East-facing Vastu compliant 2 BHK with modular kitchen, covered P1 car parking, and 24x7 solar-heated water.',
        isApproved: true,
        isAvailable: true,
        postedAt: now.subtract(const Duration(days: 3)),
      ),
      PropertyListingModel(
        id: 'prop_2',
        flatNumber: 'B-502',
        wing: 'Wing B',
        title: 'Fully Furnished 3 BHK Family Apartment',
        type: ListingType.rent,
        bhk: '3 BHK',
        areaSqFt: 1540,
        priceDisplay: 'Rs. 44,000 / month',
        furnishing: 'Fully Furnished',
        ownerName: 'Meera Krishnan',
        contactPhone: '+91 98211 66789',
        description:
            'Includes 3 ACs, refrigerator, washing machine, wardrobes, and 1 covered parking. Preferred families.',
        isApproved: true,
        isAvailable: true,
        postedAt: now.subtract(const Duration(days: 6)),
      ),
      PropertyListingModel(
        id: 'prop_3',
        flatNumber: 'C-1103',
        wing: 'Wing C',
        title: 'High-Floor 2 BHK with Balcony Garden',
        type: ListingType.rent,
        bhk: '2 BHK',
        areaSqFt: 1120,
        priceDisplay: 'Rs. 32,000 / month',
        furnishing: 'Semi-Furnished',
        ownerName: 'Tarun Malhotra',
        contactPhone: '+91 98330 44210',
        description:
            'Bright ventilation, piped gas connection, and quick access to Clubhouse & gym.',
        isApproved: false,
        isAvailable: true,
        postedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  static List<StaffMemberModel> initialStaff() {
    return [
      StaffMemberModel(
        id: 'stf_1',
        name: 'Ramesh Pawar',
        role: StaffRole.supervisor,
        shift: 'Day (07:00 AM - 07:00 PM)',
        gateOrZone: 'Main Gate & Command Desk',
        phone: '+91 97650 11223',
        isOnDuty: true,
        employeeCode: 'SEC-001',
        joinedDate: DateTime(2022, 4, 15),
      ),
      StaffMemberModel(
        id: 'stf_2',
        name: 'Mahesh Shinde',
        role: StaffRole.securityGuard,
        shift: 'Day (07:00 AM - 07:00 PM)',
        gateOrZone: 'Wing A & B Lobby',
        phone: '+91 97650 33445',
        isOnDuty: true,
        employeeCode: 'SEC-004',
        joinedDate: DateTime(2023, 1, 10),
      ),
      StaffMemberModel(
        id: 'stf_3',
        name: 'Imran Khan',
        role: StaffRole.securityGuard,
        shift: 'Night (07:00 PM - 07:00 AM)',
        gateOrZone: 'Basement P1 & P2 Patrol',
        phone: '+91 97650 55667',
        isOnDuty: false,
        employeeCode: 'SEC-009',
        joinedDate: DateTime(2023, 8, 1),
      ),
      StaffMemberModel(
        id: 'stf_4',
        name: 'Suresh Yadav',
        role: StaffRole.plumber,
        shift: 'Morning (09:00 AM - 06:00 PM)',
        gateOrZone: 'All Wings Maintenance',
        phone: '+91 98920 88112',
        isOnDuty: true,
        employeeCode: 'MNT-002',
        joinedDate: DateTime(2021, 11, 20),
      ),
      StaffMemberModel(
        id: 'stf_5',
        name: 'Prakash Jadhav',
        role: StaffRole.electrician,
        shift: 'Morning (09:00 AM - 06:00 PM)',
        gateOrZone: 'Substation & Common Lighting',
        phone: '+91 98920 44991',
        isOnDuty: true,
        employeeCode: 'MNT-005',
        joinedDate: DateTime(2022, 6, 5),
      ),
      StaffMemberModel(
        id: 'stf_6',
        name: 'Sunita Kamble',
        role: StaffRole.housekeeping,
        shift: 'Morning (07:30 AM - 03:30 PM)',
        gateOrZone: 'Wing A & Central Lawn',
        phone: '+91 98670 22334',
        isOnDuty: true,
        employeeCode: 'HKP-003',
        joinedDate: DateTime(2024, 2, 12),
      ),
    ];
  }

  static List<DomesticWorkerModel> initialDomesticWorkers() {
    return const [
      DomesticWorkerModel(
        id: 'dw_1',
        name: 'Lakshmi Bai',
        serviceType: 'House Maid',
        phone: '+91 99201 44551',
        assignedFlats: ['A-402', 'A-403', 'A-501'],
        passId: 'PASS-DW-104',
        shiftTiming: '08:00 AM - 12:30 PM',
        isVerified: true,
        isInsidePremises: true,
        idProofType: 'Aadhaar + Police Verified',
        logs: [
          WorkerAttendanceLog(timestampLabel: 'Today, 08:12 AM', gate: 'Main Gate', isEntry: true),
          WorkerAttendanceLog(timestampLabel: 'Yesterday, 12:25 PM', gate: 'Main Gate', isEntry: false),
          WorkerAttendanceLog(timestampLabel: 'Yesterday, 08:08 AM', gate: 'Main Gate', isEntry: true),
        ],
      ),
      DomesticWorkerModel(
        id: 'dw_2',
        name: 'Raju Gupta',
        serviceType: 'Car Cleaner',
        phone: '+91 99201 77882',
        assignedFlats: ['A-402', 'B-305', 'B-901'],
        passId: 'PASS-DW-118',
        shiftTiming: '06:30 AM - 09:30 AM',
        isVerified: true,
        isInsidePremises: false,
        idProofType: 'Aadhaar Verified',
        logs: [
          WorkerAttendanceLog(timestampLabel: 'Today, 09:18 AM', gate: 'Basement Gate', isEntry: false),
          WorkerAttendanceLog(timestampLabel: 'Today, 06:35 AM', gate: 'Basement Gate', isEntry: true),
        ],
      ),
      DomesticWorkerModel(
        id: 'dw_3',
        name: 'Savita Devi',
        serviceType: 'Cook',
        phone: '+91 99201 99003',
        assignedFlats: ['B-502', 'C-204'],
        passId: 'PASS-DW-131',
        shiftTiming: '07:30 AM - 11:00 AM',
        isVerified: false,
        isInsidePremises: false,
        idProofType: 'Aadhaar Pending Review',
        logs: [],
      ),
    ];
  }

  static List<EmergencyContactModel> initialEmergencyContacts() {
    return const [
      EmergencyContactModel(
        id: 'em_1',
        title: 'Main Gate Security Desk',
        subtitle: '24x7 Society Command & Intercom Ext. 100',
        phone: '+91 22 2774 0100',
        category: 'Society Helpdesk',
      ),
      EmergencyContactModel(
        id: 'em_2',
        title: 'Police Control Room',
        subtitle: 'Kharghar Police Station / National 112',
        phone: '112',
        category: 'Public Emergency',
      ),
      EmergencyContactModel(
        id: 'em_3',
        title: 'Fire Brigade',
        subtitle: 'CIDCO Fire Station Emergency',
        phone: '101',
        category: 'Public Emergency',
      ),
      EmergencyContactModel(
        id: 'em_4',
        title: 'Ambulance & Trauma Care',
        subtitle: 'Apollo / Kharghar Emergency Medical',
        phone: '108',
        category: 'Medical',
      ),
      EmergencyContactModel(
        id: 'em_5',
        title: 'Lift Breakdown Helpline',
        subtitle: 'Kone 24x7 Rescue Team (Ref: AZH-881)',
        phone: '1800 103 5663',
        category: 'Utility',
      ),
      EmergencyContactModel(
        id: 'em_6',
        title: 'Society Secretary (Priya Deshmukh)',
        subtitle: 'Emergency Committee Escalation',
        phone: '+91 98201 77410',
        category: 'Society Helpdesk',
        isAvailable24x7: false,
      ),
    ];
  }

  static List<ChatMessageModel> initialAiChat() {
    final now = DateTime.now();
    return [
      ChatMessageModel(
        id: 'msg_0',
        text:
            'Hello! I am your SocietyAI Assistant. Ask me about your maintenance dues, complaints, AGM/MOM documents, parking rules, domestic worker passes, or emergency contacts.',
        isUser: false,
        timestamp: now.subtract(const Duration(minutes: 2)),
      ),
    ];
  }
}
