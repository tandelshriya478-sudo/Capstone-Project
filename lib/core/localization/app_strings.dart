/// Supported application languages and lightweight frontend localization strings.
///
/// Ready for future backend/i18n integration (e.g., ARB/intl + user language
/// preference stored in Firebase Firestore).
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

  String get hello {
    switch (lang) {
      case AppLanguage.hindi:
        return 'नमस्ते';
      case AppLanguage.marathi:
        return 'नमस्कार';
      case AppLanguage.gujarati:
        return 'નમસ્તે';
      case AppLanguage.tamil:
        return 'வணக்கம்';
      case AppLanguage.telugu:
        return 'నమస్కారం';
      case AppLanguage.kannada:
        return 'ನಮಸ್ಕಾರ';
      case AppLanguage.bengali:
        return 'নমস্কার';
      case AppLanguage.english:
        return 'Hello';
    }
  }

  String get homeTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'होम';
      case AppLanguage.marathi:
        return 'मुख्यपृष्ठ';
      case AppLanguage.gujarati:
        return 'હોમ';
      case AppLanguage.tamil:
        return 'முகப்பு';
      case AppLanguage.telugu:
        return 'హోమ్';
      case AppLanguage.kannada:
        return 'ಮುಖಪುಟ';
      case AppLanguage.bengali:
        return 'হোম';
      case AppLanguage.english:
        return 'Home';
    }
  }

  String get complaintsTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'शिकायतें';
      case AppLanguage.marathi:
        return 'तक्रारी';
      case AppLanguage.gujarati:
        return 'ફરિયાદો';
      case AppLanguage.tamil:
        return 'புகார்கள்';
      case AppLanguage.telugu:
        return 'ఫిర్యాదులు';
      case AppLanguage.kannada:
        return 'ದೂರುಗಳು';
      case AppLanguage.bengali:
        return 'অভিযোগ';
      case AppLanguage.english:
        return 'Complaints';
    }
  }

  String get servicesTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'सेवाएं';
      case AppLanguage.marathi:
        return 'सेवा';
      case AppLanguage.gujarati:
        return 'સેવાઓ';
      case AppLanguage.tamil:
        return 'சேவைகள்';
      case AppLanguage.telugu:
        return 'సేవలు';
      case AppLanguage.kannada:
        return 'ಸೇವೆಗಳು';
      case AppLanguage.bengali:
        return 'সেবাসমূহ';
      case AppLanguage.english:
        return 'Services';
    }
  }

  String get profileTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'प्रोफ़ाइल';
      case AppLanguage.marathi:
        return 'प्रोफाइल';
      case AppLanguage.gujarati:
        return 'પ્રોફાઇલ';
      case AppLanguage.tamil:
        return 'சுயவிவரம்';
      case AppLanguage.telugu:
        return 'ప్రొఫైల్';
      case AppLanguage.kannada:
        return 'ಪ್ರೊಫೈಲ್';
      case AppLanguage.bengali:
        return 'প্রোফাইল';
      case AppLanguage.english:
        return 'Profile';
    }
  }

  String get overviewTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'सारांश';
      case AppLanguage.marathi:
        return 'आढावा';
      case AppLanguage.gujarati:
        return 'સારાંશ';
      case AppLanguage.tamil:
        return 'மேலோட்டம்';
      case AppLanguage.telugu:
        return 'సారాంశం';
      case AppLanguage.kannada:
        return 'ಅವಲೋಕನ';
      case AppLanguage.bengali:
        return 'সংক্ষিপ্ত';
      case AppLanguage.english:
        return 'Overview';
    }
  }

  String get operationsTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'प्रबंधन';
      case AppLanguage.marathi:
        return 'व्यवस्थापन';
      case AppLanguage.gujarati:
        return 'સંચાલન';
      case AppLanguage.tamil:
        return 'செயல்பாடு';
      case AppLanguage.telugu:
        return 'నిర్వహణ';
      case AppLanguage.kannada:
        return 'ನಿರ್ವಹಣೆ';
      case AppLanguage.bengali:
        return 'পরিচালনা';
      case AppLanguage.english:
        return 'Operations';
    }
  }

  String get analyticsTab {
    switch (lang) {
      case AppLanguage.hindi:
        return 'विश्लेषण';
      case AppLanguage.marathi:
        return 'विश्लेषण';
      case AppLanguage.gujarati:
        return 'વિશ્લેષણ';
      case AppLanguage.tamil:
        return 'பகுப்பாய்வு';
      case AppLanguage.telugu:
        return 'విశ్లేషణ';
      case AppLanguage.kannada:
        return 'ವಿಶ್ಲೇಷಣೆ';
      case AppLanguage.bengali:
        return 'বিশ্লেষণ';
      case AppLanguage.english:
        return 'Analytics';
    }
  }

  String get announcementsTitle {
    switch (lang) {
      case AppLanguage.hindi:
        return 'सोसाइटी सूचनाएं';
      case AppLanguage.marathi:
        return 'सोसायटी सूचना';
      case AppLanguage.gujarati:
        return 'સોસાયટી સૂચનાઓ';
      case AppLanguage.tamil:
        return 'சொசைட்டி அறிவிப்புகள்';
      case AppLanguage.telugu:
        return 'సొసైటీ ప్రకటనలు';
      case AppLanguage.kannada:
        return 'ಸೊಸೈಟಿ ಪ್ರಕಟಣೆಗಳು';
      case AppLanguage.bengali:
        return 'সোসাইটি ঘোষণা';
      case AppLanguage.english:
        return 'Society Announcements';
    }
  }

  String get quickAccessTitle {
    switch (lang) {
      case AppLanguage.hindi:
        return 'त्वरित सेवाएं';
      case AppLanguage.marathi:
        return 'जलद सेवा';
      case AppLanguage.gujarati:
        return 'ઝડપી સેવાઓ';
      case AppLanguage.tamil:
        return 'விரைவு அணுகல்';
      case AppLanguage.telugu:
        return 'త్వరిత సేవలు';
      case AppLanguage.kannada:
        return 'ತ್ವರಿತ ಸೇವೆಗಳು';
      case AppLanguage.bengali:
        return 'দ্রুত সেবা';
      case AppLanguage.english:
        return 'Quick Access';
    }
  }
}
