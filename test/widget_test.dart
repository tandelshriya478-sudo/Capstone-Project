import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:society_management_app/core/constants/app_constants.dart';
import 'package:society_management_app/main.dart';
import 'package:society_management_app/screens/auth/login_screen.dart';
import 'package:society_management_app/screens/auth/welcome_screen.dart';
import 'package:society_management_app/services/ai_service.dart';
import 'package:society_management_app/services/society_state.dart';
import 'package:society_management_app/services/state_scope.dart';

void main() {
  testWidgets('Splash navigates to Welcome and Login validates inputs', (tester) async {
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

    // Tap sign in without credentials to verify form validation
    await tester.ensureVisible(find.text('Sign In as Resident'));
    await tester.tap(find.text('Sign In as Resident'));
    await tester.pump();
    expect(find.text('Email address is required'), findsOneWidget);

    // Demo Resident quick autofill and sign in
    await tester.ensureVisible(find.text('Demo Resident'));
    await tester.tap(find.text('Demo Resident'));
    await tester.pump();

    await tester.ensureVisible(find.text('Sign In as Resident'));
    await tester.tap(find.text('Sign In as Resident'));
    await tester.pumpAndSettle();

    expect(find.text('Society Announcements'), findsOneWidget);

    // Navigate to AI Hub tab
    await tester.tap(find.text('AI Hub'));
    await tester.pumpAndSettle();
    expect(find.text('AI Society Assistant'), findsOneWidget);
  });

  testWidgets('Committee dashboard renders analytics and operations tabs', (tester) async {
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
}
