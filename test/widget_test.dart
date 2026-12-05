import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:society_management_app/core/constants/app_constants.dart';
import 'package:society_management_app/core/localization/app_strings.dart';
import 'package:society_management_app/core/localization/translations_en_hi_mr.dart';
import 'package:society_management_app/main.dart';
import 'package:society_management_app/screens/auth/language_selection_screen.dart';
import 'package:society_management_app/screens/auth/login_screen.dart';
import 'package:society_management_app/screens/auth/welcome_screen.dart';
import 'package:society_management_app/services/ai_service.dart';
import 'package:society_management_app/services/society_state.dart';
import 'package:society_management_app/services/state_scope.dart';

void main() {
  test('All 8 languages provide complete non-empty translations for every key', () {
    for (final lang in AppLanguage.values) {
      final map = AppStrings.mapFor(lang);
      for (final key in enTranslations.keys) {
        expect(
          map.containsKey(key) && map[key]!.trim().isNotEmpty,
          isTrue,
          reason: 'Missing or empty key "$key" in ${lang.englishName}',
        );
      }
    }
  });

  testWidgets('Splash -> Welcome -> Login -> Language Selection (Hindi) -> Localized Resident App',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const SocietyAiApp());
    expect(find.text(AppConstants.appName), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Login to Your Account'));
    await tester.tap(find.text('Login to Your Account'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Sign In as Resident'));
    await tester.tap(find.text('Sign In as Resident'));
    await tester.pump();
    expect(find.text('Email address is required'), findsOneWidget);

    await tester.ensureVisible(find.text('Demo Resident'));
    await tester.tap(find.text('Demo Resident'));
    await tester.pump();

    await tester.ensureVisible(find.text('Sign In as Resident'));
    await tester.tap(find.text('Sign In as Resident'));
    await tester.pumpAndSettle();

    expect(find.byType(LanguageSelectionScreen), findsOneWidget);
    expect(find.text('What language do you prefer?'), findsOneWidget);

    // Choose Hindi and verify every UI section switches to Hindi
    await tester.tap(find.text('हिन्दी'));
    await tester.pump();
    await tester.tap(find.text('आगे बढ़ें: Hindi'));
    await tester.pumpAndSettle();

    expect(find.text('सोसाइटी सूचनाएं'), findsOneWidget);
    expect(find.text('त्वरित सेवाएं'), findsOneWidget);
    expect(find.text('वार्षिक आम सभा (AGM) सूचना - 2026'), findsOneWidget);

    // Check Complaints tab in Hindi (including dummy complaint text)
    await tester.tap(find.text('शिकायतें'));
    await tester.pumpAndSettle();
    expect(find.text('विंग A शाफ्ट से चौथी मंजिल के पास पानी का रिसाव'),
        findsOneWidget);

    // Check Services tab in Hindi
    await tester.tap(find.text('सेवाएं'));
    await tester.pumpAndSettle();
    expect(find.text('सभी सोसाइटी सेवाएं'), findsOneWidget);

    // Check AI Hub tab in Hindi
    await tester.tap(find.text('एआई हब'));
    await tester.pumpAndSettle();
    expect(find.text('एआई सोसाइटी सहायक'), findsOneWidget);
  });

  testWidgets('Committee login -> Language Selection -> Analytics & Operations tabs',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Demo Committee'));
    await tester.tap(find.text('Demo Committee'));
    await tester.pump();
    await tester.ensureVisible(find.text('Sign In as Committee Member'));
    await tester.tap(find.text('Sign In as Committee Member'));
    await tester.pumpAndSettle();

    expect(find.byType(LanguageSelectionScreen), findsOneWidget);
    await tester.tap(find.text('Continue in English'));
    await tester.pumpAndSettle();

    expect(find.text('Committee Console'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);

    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Complaint Trend (6 Months)'), findsOneWidget);

    await tester.tap(find.text('Operations'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Announcements'), findsOneWidget);
  });

  test('AiService predicts complaint metadata and searches documents', () {
    final state = SocietyState();
    final pred = AiService.predictComplaintMetadata(
      'Urgent water pipe leakage',
      'Heavy water seepage near main shaft',
    );
    expect(pred.category, ComplaintCategory.plumbing);
    expect(pred.priority, ComplaintPriority.high);

    final matches = AiService.searchDocuments('solar rooftop', state.documents);
    expect(matches, isNotEmpty);
    expect(matches.first.document.type, DocumentType.agm);
  });

  testWidgets('Dark mode toggle switches MaterialApp themeMode between light and dark',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const SocietyAiApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Login to Your Account'));
    await tester.tap(find.text('Login to Your Account'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Demo Resident'));
    await tester.tap(find.text('Demo Resident'));
    await tester.pump();
    await tester.ensureVisible(find.text('Sign In as Resident'));
    await tester.tap(find.text('Sign In as Resident'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue in English'));
    await tester.pumpAndSettle();

    MaterialApp app = tester.widget(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);

    // Toggle dark mode from AppBar icon
    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();

    app = tester.widget(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);

    // Navigate to Profile tab and verify Dark Mode switch reflects state and toggles back
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Dark Mode'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    app = tester.widget(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
  });
}
