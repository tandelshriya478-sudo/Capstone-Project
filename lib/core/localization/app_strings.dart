import '../constants/app_constants.dart';
import 'dummy_translations_hi_mr_gu.dart';
import 'dummy_translations_ta_te_kn_bn.dart';
import 'translations_en_hi_mr.dart';
import 'translations_gu_ta_te.dart';
import 'translations_kn_bn.dart';

/// Supported application languages and complete frontend localization helper.
enum AppLanguage {
  english(
    code: 'en',
    englishName: 'English',
    nativeName: 'English',
    greetingPreview: 'Welcome to your Society Portal',
    shortBadge: 'EN',
  ),
  hindi(
    code: 'hi',
    englishName: 'Hindi',
    nativeName: 'हिन्दी',
    greetingPreview: 'आपकी सोसाइटी पोर्टल में स्वागत है',
    shortBadge: 'हिं',
  ),
  marathi(
    code: 'mr',
    englishName: 'Marathi',
    nativeName: 'मराठी',
    greetingPreview: 'तुमच्या सोसायटी पोर्टलवर स्वागत आहे',
    shortBadge: 'म',
  ),
  gujarati(
    code: 'gu',
    englishName: 'Gujarati',
    nativeName: 'ગુજરાતી',
    greetingPreview: 'તમારી સોસાયટી પોર્ટલમાં સ્વાગત છે',
    shortBadge: 'ગુ',
  ),
  tamil(
    code: 'ta',
    englishName: 'Tamil',
    nativeName: 'தமிழ்',
    greetingPreview: 'உங்கள் சொசைட்டி போர்ட்டலுக்கு வரவேற்கிறோம்',
    shortBadge: 'த',
  ),
  telugu(
    code: 'te',
    englishName: 'Telugu',
    nativeName: 'తెలుగు',
    greetingPreview: 'మీ సొసైటీ పోర్టల్‌కు స్వాగతం',
    shortBadge: 'తె',
  ),
  kannada(
    code: 'kn',
    englishName: 'Kannada',
    nativeName: 'ಕನ್ನಡ',
    greetingPreview: 'ನಿಮ್ಮ ಸೊಸೈಟಿ ಪೋರ್ಟಲ್‌ಗೆ ಸ್ವಾಗತ',
    shortBadge: 'ಕ',
  ),
  bengali(
    code: 'bn',
    englishName: 'Bengali',
    nativeName: 'বাংলা',
    greetingPreview: 'আপনার সোসাইটি পোর্টালে স্বাগতম',
    shortBadge: 'বাং',
  );

  final String code;
  final String englishName;
  final String nativeName;
  final String greetingPreview;
  final String shortBadge;

  const AppLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.greetingPreview,
    required this.shortBadge,
  });
}

class AppStrings {
  final AppLanguage lang;
  const AppStrings(this.lang);

  static Map<String, String> mapFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.english:
        return enTranslations;
      case AppLanguage.hindi:
        return hiTranslations;
      case AppLanguage.marathi:
        return mrTranslations;
      case AppLanguage.gujarati:
        return guTranslations;
      case AppLanguage.tamil:
        return taTranslations;
      case AppLanguage.telugu:
        return teTranslations;
      case AppLanguage.kannada:
        return knTranslations;
      case AppLanguage.bengali:
        return bnTranslations;
    }
  }

  Map<String, String> get _map => mapFor(lang);

  String tr(String key) => _map[key] ?? enTranslations[key] ?? key;

  // Common convenient getters
  String get hello => tr('hello');
  String get homeTab => tr('tab_home');
  String get complaintsTab => tr('tab_complaints');
  String get aiHubTab => tr('tab_ai_hub');
  String get servicesTab => tr('tab_services');
  String get profileTab => tr('tab_profile');
  String get overviewTab => tr('tab_overview');
  String get operationsTab => tr('tab_operations');
  String get analyticsTab => tr('tab_analytics');
  String get announcementsTitle => tr('society_announcements');
  String get quickAccessTitle => tr('quick_access');

  // Enum translators
  String roleLabel(UserRole r) =>
      r == UserRole.resident ? tr('role_resident') : tr('role_committee');

  String docTypeLabel(DocumentType t) {
    switch (t) {
      case DocumentType.mom:
        return tr('doc_mom');
      case DocumentType.agm:
        return tr('doc_agm');
      case DocumentType.eventLetter:
        return tr('doc_event');
      case DocumentType.circular:
        return tr('doc_circular');
    }
  }

  String priorityLabel(ComplaintPriority p) {
    switch (p) {
      case ComplaintPriority.low:
        return tr('prio_low');
      case ComplaintPriority.medium:
        return tr('prio_medium');
      case ComplaintPriority.high:
        return tr('prio_high');
    }
  }

  String statusLabel(ComplaintStatus s) {
    switch (s) {
      case ComplaintStatus.pending:
        return tr('stat_pending');
      case ComplaintStatus.inProgress:
        return tr('stat_in_progress');
      case ComplaintStatus.resolved:
        return tr('stat_resolved');
    }
  }

  String categoryLabel(ComplaintCategory c) {
    switch (c) {
      case ComplaintCategory.plumbing:
        return tr('cat_plumbing');
      case ComplaintCategory.electrical:
        return tr('cat_electrical');
      case ComplaintCategory.security:
        return tr('cat_security');
      case ComplaintCategory.housekeeping:
        return tr('cat_housekeeping');
      case ComplaintCategory.parking:
        return tr('cat_parking');
      case ComplaintCategory.lift:
        return tr('cat_lift');
      case ComplaintCategory.noise:
        return tr('cat_noise');
    }
  }

  String txTypeLabel(TransactionType t) =>
      t == TransactionType.income ? tr('tx_income') : tr('tx_expense');

  String parkingStatusLabel(ParkingStatus s) {
    switch (s) {
      case ParkingStatus.occupied:
        return tr('pk_occupied');
      case ParkingStatus.vacant:
        return tr('pk_vacant');
      case ParkingStatus.visitor:
        return tr('pk_visitor');
    }
  }

  String vehicleTypeLabel(VehicleType v) {
    switch (v) {
      case VehicleType.fourWheeler:
        return tr('vt_4w');
      case VehicleType.twoWheeler:
        return tr('vt_2w');
      case VehicleType.ev:
        return tr('vt_ev');
    }
  }

  String listingTypeLabel(ListingType l) =>
      l == ListingType.sale ? tr('lst_sale') : tr('lst_rent');

  String staffRoleLabel(StaffRole r) {
    switch (r) {
      case StaffRole.securityGuard:
        return tr('stf_guard');
      case StaffRole.supervisor:
        return tr('stf_supervisor');
      case StaffRole.housekeeping:
        return tr('stf_housekeeping');
      case StaffRole.electrician:
        return tr('stf_electrician');
      case StaffRole.plumber:
        return tr('stf_plumber');
      case StaffRole.gardener:
        return tr('stf_gardener');
    }
  }

  /// Looks up localized dummy record content by [key], falling back to [fallback]
  /// for English or newly created user-typed records.
  String dummy(String key, String fallback) {
    if (lang == AppLanguage.english) return fallback;
    final map = _dummyMapFor(lang);
    return map[key] ?? fallback;
  }

  static Map<String, String> _dummyMapFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.english:
        return const {};
      case AppLanguage.hindi:
        return hiDummyContent;
      case AppLanguage.marathi:
        return mrDummyContent;
      case AppLanguage.gujarati:
        return guDummyContent;
      case AppLanguage.tamil:
        return taDummyContent;
      case AppLanguage.telugu:
        return teDummyContent;
      case AppLanguage.kannada:
        return knDummyContent;
      case AppLanguage.bengali:
        return bnDummyContent;
    }
  }

  /// Translates common domain tags stored in dummy data (e.g. 'Maintenance', 'Cook').
  String term(String raw) {
    const uiMap = {
      'Meeting': 'term_meeting',
      'Maintenance': 'term_maintenance',
      'Event': 'term_event',
      'Security': 'term_security',
      'Electricity': 'term_electricity',
      'Lift AMC': 'term_lift_amc',
      'Housekeeping': 'cat_housekeeping',
      'Amenities': 'term_amenities',
      'Repairs': 'term_repairs',
      'Public Emergency': 'term_public_emergency',
      'Society Helpdesk': 'term_society_helpdesk',
      'Medical': 'term_medical',
      'Utility': 'term_utility',
      'House Maid': 'term_house_maid',
      'Cook': 'term_cook',
      'Driver': 'term_driver',
      'Nanny': 'term_nanny',
      'Car Cleaner': 'term_car_cleaner',
      'Unfurnished': 'term_unfurnished',
      'Semi-Furnished': 'term_semi_furnished',
      'Fully Furnished': 'term_fully_furnished',
      'All Residents': 'term_all_residents',
    };
    final uiKey = uiMap[raw];
    if (uiKey != null) return tr(uiKey);

    const dummyKeyMap = {
      'Wing A & B': 'ann_2.aud',
      'Vehicle Owners': 'ann_4.aud',
      'Priya Deshmukh (Secretary)': 'ann_1.author',
      'Rajesh Kulkarni (Treasurer)': 'ann_2.author',
      'Cultural Committee': 'ann_3.author',
      'Security Sub-Committee': 'ann_4.author',
      'December 2026': 'month_dec_2026',
      'November 2026': 'month_nov_2026',
      'Basement P1': 'level_Basement P1',
      'Basement P2': 'level_Basement P2',
      'Stilt Wing A': 'level_Stilt Wing A',
      'Main Gate Visitor Zone': 'level_Main Gate Visitor Zone',
      'Day (07:00 AM - 07:00 PM)': 'shift_day',
      'Night (07:00 PM - 07:00 AM)': 'shift_night',
      'Morning (09:00 AM - 06:00 PM)': 'shift_morning',
      'Morning (07:30 AM - 03:30 PM)': 'shift_hk',
      'Aadhaar + Police Verified': 'id_aadhaar_police',
      'Aadhaar Verified': 'id_aadhaar',
      'Aadhaar Pending Review': 'id_pending',
    };
    final dKey = dummyKeyMap[raw];
    if (dKey != null) return dummy(dKey, raw);
    return raw;
  }
}
