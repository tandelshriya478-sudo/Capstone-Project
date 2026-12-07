import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:society_management_app/core/constants/app_constants.dart';
import 'package:society_management_app/core/localization/app_strings.dart';
import 'package:society_management_app/core/localization/translations_en_hi_mr.dart';
import 'package:society_management_app/core/theme/app_theme.dart';
import 'package:society_management_app/main.dart';
import 'package:society_management_app/screens/auth/auth_status_screen.dart';
import 'package:society_management_app/screens/auth/committee_register_screen.dart';
import 'package:society_management_app/screens/auth/language_selection_screen.dart';
import 'package:society_management_app/screens/auth/login_screen.dart';
import 'package:society_management_app/screens/auth/pending_approval_screen.dart';
import 'package:society_management_app/screens/auth/register_screen.dart';
import 'package:society_management_app/screens/auth/society_register_screen.dart';
import 'package:society_management_app/screens/auth/welcome_screen.dart';
import 'package:society_management_app/screens/committee/member_management_screen.dart';
import 'package:society_management_app/services/ai_service.dart';
import 'package:society_management_app/services/society_backend.dart';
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

  testWidgets(
      'Splash -> Welcome -> Common Login -> Language Selection (Hindi) -> Localized Resident App',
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

    // Tap sign in without credentials to verify form validation
    final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pump();
    expect(find.text('Email or mobile number is required'), findsOneWidget);

    // Demo Resident quick autofill and common login
    await tester.ensureVisible(find.text('Demo Resident'));
    await tester.tap(find.text('Demo Resident'));
    await tester.pump();

    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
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

  testWidgets(
      'Common Login redirects Committee -> Language Selection -> Analytics & Operations tabs',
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
    final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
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
    expect(find.text('Residents & Committee Access'), findsOneWidget);
    expect(find.text('Manage Announcements'), findsOneWidget);
  });

  testWidgets('Pending resident is blocked from Resident Dashboard on login',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    state.registerResident(
      name: 'Riya Patel',
      email: 'riya.patel@example.com',
      phone: '9820999888',
      societyId: AppConstants.defaultSocietyId,
      wing: 'Wing A',
      flatNumber: 'A-105',
      password: 'Password@123',
    );

    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      '9820999888',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Password@123',
    );
    final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pumpAndSettle();

    expect(find.byType(AuthStatusScreen), findsOneWidget);
    expect(find.text('Pending Committee Approval'), findsOneWidget);
    expect(state.isAuthenticated, isFalse);
  });

  testWidgets(
      '4-Step Resident Registration verifies Society ID, collects details, and submits',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(
          home: RegisterScreen(),
        ),
      ),
    );

    // Step 1: invalid Society ID opens Invalid Society ID status screen
    await tester.enterText(find.byType(TextFormField).first, 'INVALID99');
    await tester.tap(find.text('Verify Society & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid Society ID'), findsWidgets);
    await tester.tap(find.text('Try Another Society ID'));
    await tester.pumpAndSettle();

    // Valid Society ID proceeds to Step 2 (Personal Details)
    await tester.enterText(find.byType(TextFormField).first, 'AHCHS001');
    await tester.pump();
    expect(find.text(AppConstants.societyName), findsOneWidget);
    await tester.tap(find.text('Verify Society & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 4: Personal Details'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Ananya Kulkarni');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'ananya@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), '9820111222');
    await tester.enterText(find.byType(TextFormField).at(3), 'Secret@123');
    await tester.enterText(find.byType(TextFormField).at(4), 'Secret@123');
    await tester.ensureVisible(find.text('Next: Flat Details'));
    await tester.tap(find.text('Next: Flat Details'));
    await tester.pumpAndSettle();

    // Step 3: Flat Details + Ownership Status
    expect(find.text('Step 3 of 4: Flat Details'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'B-302');
    await tester.tap(find.text('Tenant'));
    await tester.pump();
    await tester.ensureVisible(find.text('Review & Submit'));
    await tester.tap(find.text('Review & Submit'));
    await tester.pumpAndSettle();

    // Step 4: Review & Submit
    expect(find.text('Step 4 of 4: Review & Submit'), findsOneWidget);
    expect(find.text('Ananya Kulkarni'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
    await tester.ensureVisible(find.text('Submit Registration'));
    await tester.tap(find.text('Submit Registration'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthStatusScreen), findsOneWidget);
    expect(find.text('Registration Submitted'), findsWidgets);
    expect(find.text('Pending Approval'), findsWidgets);
  });

  testWidgets(
      '4-Step Committee Registration requires valid invite code and admin approval',
      (tester) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(
          home: CommitteeRegisterScreen(),
        ),
      ),
    );

    // Invalid invitation code shows Invalid Invitation Code status screen
    await tester.enterText(find.byType(TextFormField).at(0), 'AHCHS001');
    await tester.enterText(find.byType(TextFormField).at(1), 'WRONG-CODE');
    await tester.tap(find.text('Verify Invitation & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid Invitation Code'), findsWidgets);
    await tester.tap(find.text('Re-enter Invitation Code'));
    await tester.pumpAndSettle();

    // Valid Society ID + Committee Invitation Code
    await tester.enterText(
        find.byType(TextFormField).at(1), AppConstants.defaultCommitteeInviteCode);
    await tester.tap(find.text('Verify Invitation & Continue'));
    await tester.pumpAndSettle();

    // Step 2: Personal Details
    expect(find.text('Step 2 of 4: Personal Details'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Vikram Deshpande');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'vikram.treasurer@azureheights.in');
    await tester.enterText(find.byType(TextFormField).at(2), '9820777666');
    await tester.enterText(find.byType(TextFormField).at(3), 'C-501');
    await tester.enterText(find.byType(TextFormField).at(4), 'Treas@123');
    await tester.enterText(find.byType(TextFormField).at(5), 'Treas@123');
    await tester.tap(find.text('Next: Committee Position'));
    await tester.pumpAndSettle();

    // Step 3: Select Committee Position (Treasurer)
    expect(find.text('Step 3 of 4: Committee Position'), findsOneWidget);
    await tester.tap(find.text('Treasurer'));
    await tester.pump();
    await tester.tap(find.text('Review & Submit'));
    await tester.pumpAndSettle();

    // Step 4: Submit -> Pending Verification
    await tester.tap(find.text('Submit Registration'));
    await tester.pumpAndSettle();
    expect(find.text('Pending Verification'), findsWidgets);

    // Applicant cannot access Committee Dashboard before admin approval
    final pendingLogin = state.loginWithCredentials(
      identifier: 'vikram.treasurer@azureheights.in',
      password: 'Treas@123',
    );
    expect(pendingLogin.status, AuthStatus.pendingApproval);
    expect(state.isCommittee, isFalse);

    // Authorized admin approves applicant and assigns Treasurer role
    state.loginWithCredentials(
      identifier: 'priya.committee@azureheights.in',
      password: 'Society@123',
    );
    final applicants = state.societyCommitteeApplicants;
    expect(applicants.length, 1);
    expect(applicants.first.requestedPosition, 'Treasurer');
    state.reviewCommitteeApplicant(
      userId: applicants.first.id,
      approve: true,
      assignedDesignation: 'Treasurer',
    );

    // Approved committee member now authenticates into Committee role
    final approvedLogin = state.loginWithCredentials(
      identifier: 'vikram.treasurer@azureheights.in',
      password: 'Treas@123',
    );
    expect(approvedLogin.isAuthenticated, isTrue);
    expect(state.isCommittee, isTrue);
    expect(state.currentUser?.designation, 'Treasurer');
  });

  testWidgets('New Society Registration generates Society ID and Invite Code',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(
          home: SocietyRegisterScreen(),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Green Valley Co-op Housing Society',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Pune 411001');
    await tester.enterText(find.byType(TextFormField).at(2), '2');
    await tester.tap(find.text('Next: Administrator Account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Suresh Kulkarni');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'suresh@gvchs.in');
    await tester.enterText(find.byType(TextFormField).at(2), '9820123456');
    await tester.enterText(find.byType(TextFormField).at(3), 'Admin@123');
    await tester.enterText(find.byType(TextFormField).at(4), 'Admin@123');
    await tester.ensureVisible(find.text('Register Society'));
    await tester.tap(find.text('Register Society'));
    await tester.pumpAndSettle();

    expect(find.text('GVCHS001'), findsOneWidget);
    expect(find.text('Committee Invitation Code (Secure)'), findsOneWidget);
    expect(find.text('Continue to Committee Dashboard'), findsOneWidget);
  });

  testWidgets('All 7 AuthStatusScreen states render cleanly in dark mode',
      (tester) async {
    for (final statusType in AuthStatusType.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: AuthStatusScreen(type: statusType),
        ),
      );
      expect(find.byType(AuthStatusScreen), findsOneWidget);
    }
  });

  test('Society registration, ID generation, RBAC, and multi-society isolation',
      () {
    final state = SocietyState();

    // 1. Register a new society -> generates GVCHS001 & initial committee admin
    final created = state.registerSociety(
      societyName: 'Green Valley Co-op Housing Society',
      address: 'Pune - 411001',
      buildingCount: 2,
      adminName: 'Suresh Kulkarni',
      adminEmail: 'admin@greenvalley.in',
      adminPhone: '9811100001',
      password: 'Admin@123',
    );
    expect(created.society.id, 'GVCHS001');
    expect(created.society.wings, ['Wing A', 'Wing B']);
    expect(created.admin.role, UserRole.committee);
    expect(created.admin.isSocietyAdmin, isTrue);
    expect(created.admin.canVerifyResidents, isTrue);
    expect(created.admin.canManageCommittee, isTrue);

    // Duplicate initials increment sequence -> GVCHS002
    final second = state.registerSociety(
      societyName: 'Green Valley Co-op Housing Society',
      adminName: 'Meera Joshi',
      adminEmail: 'admin2@greenvalley.in',
      adminPhone: '9811100002',
      password: 'Admin@123',
    );
    expect(second.society.id, 'GVCHS002');

    // 2. Register resident in GVCHS001 -> defaults to Pending Approval & Resident role
    expect(
      () => state.registerResident(
        name: 'Bad Society',
        email: 'bad@example.com',
        phone: '9800000000',
        societyId: 'UNKNOWN999',
        flatNumber: 'A-101',
        password: 'Password@1',
      ),
      throwsA(isA<SocietyAuthException>()),
    );

    final reg = state.registerResident(
      name: 'Nikhil Rao',
      email: 'nikhil@greenvalley.in',
      phone: '9811100010',
      societyId: 'GVCHS001',
      wing: 'Wing A',
      flatNumber: 'A-201',
      password: 'User@123',
    );
    expect(reg.user.role, UserRole.resident);
    expect(reg.user.approvalStatus, ApprovalStatus.pending);
    expect(reg.user.societyId, 'GVCHS001');

    // Pending resident cannot access dashboard or society data
    final pendingLogin = state.loginWithCredentials(
      identifier: '9811100010',
      password: 'User@123',
    );
    expect(pendingLogin.status, AuthStatus.pendingApproval);
    expect(state.announcements, isEmpty);

    // 3. Cross-society isolation: AHCHS001 committee CANNOT approve GVCHS001 resident
    final ahLogin = state.loginWithCredentials(
      identifier: 'priya.committee@azureheights.in',
      password: 'Society@123',
    );
    expect(ahLogin.isAuthenticated, isTrue);
    expect(
      () => state.reviewResidentRegistration(
        userId: reg.user.id,
        approve: true,
      ),
      throwsA(isA<SocietyAccessException>()),
    );

    // 4. GVCHS001 admin logs in, sees isolated data (0 Azure Heights items), approves Nikhil
    final gvLogin = state.loginWithCredentials(
      identifier: 'admin@greenvalley.in',
      password: 'Admin@123',
    );
    expect(gvLogin.isAuthenticated, isTrue);
    expect(state.announcements, isEmpty);
    expect(state.complaints, isEmpty);

    state.addAnnouncement(
      title: 'GVCHS Welcome Notice',
      message: 'Welcome to Green Valley Society!',
      category: 'General',
      audience: 'All Residents',
    );
    expect(state.announcements.length, 1);

    state.reviewResidentRegistration(userId: reg.user.id, approve: true);

    // Authorized admin adds another committee member without manage-committee rights
    final treasurer = state.addCommitteeMember(
      name: 'Anita Shah',
      email: 'treasurer@greenvalley.in',
      phone: '9811100020',
      designation: 'Treasurer',
      password: 'Treas@123',
      canVerifyResidents: true,
      canManageCommittee: false,
    );
    expect(treasurer.societyId, 'GVCHS001');
    expect(treasurer.role, UserRole.committee);

    // Approved resident logs in via mobile number -> sees GVCHS001 announcement only
    final approvedLogin = state.loginWithCredentials(
      identifier: '9811100010',
      password: 'User@123',
    );
    expect(approvedLogin.isAuthenticated, isTrue);
    expect(state.isApprovedResident, isTrue);
    expect(state.announcements.length, 1);
    expect(state.announcements.first.title, 'GVCHS Welcome Notice');

    // Resident cannot perform committee-only backend operations
    expect(
      () => state.addAnnouncement(
        title: 'Unauthorized',
        message: 'Should fail',
        category: 'General',
        audience: 'All',
      ),
      throwsA(isA<SocietyAccessException>()),
    );
    expect(
      () => state.addCommitteeMember(
        name: 'Hack',
        email: 'hack@greenvalley.in',
        phone: '9811100099',
        designation: 'Admin',
        password: 'Hack@123',
      ),
      throwsA(isA<SocietyAccessException>()),
    );

    // Azure Heights resident does NOT see GVCHS001 announcement
    state.loginWithCredentials(
      identifier: 'aarav.sharma@azureheights.in',
      password: 'Society@123',
    );
    expect(
      state.announcements.any((a) => a.title == 'GVCHS Welcome Notice'),
      isFalse,
    );
  });

  test('AiService predicts complaint metadata and searches documents', () {
    final state = SocietyState();
    state.loginWithCredentials(
      identifier: 'aarav.sharma@azureheights.in',
      password: 'Society@123',
    );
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
    final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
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

  test(
      'Building Admin, multi-designation pending committee, Resident Code login, designation update, and duplicate approval guard',
      () {
    final state = SocietyState();

    // 1. Register building with Building Admin + pending Chairman & Treasurer
    final created = state.registerSociety(
      societyName: 'Ocean View Residency',
      buildingCount: 2,
      adminName: 'Rakesh Nair',
      adminEmail: 'rakesh@oceanview.in',
      adminPhone: '9833000001',
      password: 'Password@123',
      committeeMembers: const [
        InitialCommitteeMemberDraft(
          name: 'Meera Kulkarni',
          email: 'meera@oceanview.in',
          phone: '9833000002',
          designation: 'Chairman',
          flatNumber: 'A-101',
          password: 'Password@123',
        ),
        InitialCommitteeMemberDraft(
          name: 'Dev Patel',
          email: 'dev@oceanview.in',
          phone: '9833000003',
          designation: 'Treasurer',
          residentCode: 'RES-OVR001-B202',
          password: 'Password@123',
        ),
      ],
    );

    expect(created.society.buildingAdminId, created.admin.id);
    expect(state.isBuildingAdmin, isTrue);
    expect(created.committeeMembers.length, 2);
    final chair = created.committeeMembers[0];
    final treasurer = created.committeeMembers[1];
    expect(chair.approvalStatus, ApprovalStatus.pending);
    expect(chair.canVerifyResidents, isFalse);
    expect(treasurer.approvalStatus, ApprovalStatus.pending);

    // 2. Pending committee member cannot log into Committee Dashboard or approve anything
    final pendingChairLogin = state.loginWithCredentials(
      identifier: 'meera@oceanview.in',
      password: 'Password@123',
    );
    expect(pendingChairLogin.status, AuthStatus.pendingApproval);
    expect(state.isCommittee, isFalse);

    // 3. Building Admin logs in, approves Chairman, rejects Treasurer, updates Chairman designation
    state.loginWithCredentials(
      identifier: 'rakesh@oceanview.in',
      password: 'Password@123',
    );
    final approvedChair =
        state.reviewCommitteeMember(memberId: chair.id, approve: true);
    expect(approvedChair.approvalStatus, ApprovalStatus.approved);
    expect(approvedChair.canVerifyResidents, isTrue);
    expect(approvedChair.canManageCommittee, isFalse);

    final rejectedTreasurer =
        state.reviewCommitteeMember(memberId: treasurer.id, approve: false);
    expect(rejectedTreasurer.approvalStatus, ApprovalStatus.rejected);

    // Duplicate review on committee member throws SocietyAccessException
    expect(
      () => state.reviewCommitteeMember(memberId: chair.id, approve: false),
      throwsA(isA<SocietyAccessException>()),
    );

    // 4. Register residents & log in via Resident Code (Pending / Rejected / Approved)
    final residentReg = state.registerResident(
      name: 'Aditi Rao',
      email: 'aditi@oceanview.in',
      phone: '9833000010',
      societyId: created.society.id,
      wing: 'Wing A',
      flatNumber: 'A-102',
      password: 'Password@123',
    );
    final rejectedResidentReg = state.registerResident(
      name: 'Kunal Shah',
      email: 'kunal@oceanview.in',
      phone: '9833000011',
      societyId: created.society.id,
      wing: 'Wing B',
      flatNumber: 'B-301',
      password: 'Password@123',
    );
    expect(residentReg.user.residentCode, isNotNull);

    final pendingCodeOutcome = state.loginWithResidentCode(
      residentCode: residentReg.user.residentCode!,
    );
    expect(pendingCodeOutcome.status, AuthStatus.pendingApproval);

    // 5. Approved Chairman logs in: CANNOT approve committee members or permissions, CAN approve/reject resident
    state.loginWithCredentials(
      identifier: 'meera@oceanview.in',
      password: 'Password@123',
    );
    expect(state.isCommittee, isTrue);
    expect(state.isBuildingAdmin, isFalse);
    expect(state.canVerifyResidents, isTrue);

    expect(
      () => state.reviewCommitteeMember(memberId: treasurer.id, approve: true),
      throwsA(isA<SocietyAccessException>()),
    );

    final approvedRes = state.reviewResidentRegistration(
      userId: residentReg.user.id,
      approve: true,
    );
    expect(approvedRes.approvalStatus, ApprovalStatus.approved);

    final rejectedRes = state.reviewResidentRegistration(
      userId: rejectedResidentReg.user.id,
      approve: false,
    );
    expect(rejectedRes.approvalStatus, ApprovalStatus.rejected);

    // Duplicate resident approval throws SocietyAccessException
    expect(
      () => state.reviewResidentRegistration(
        userId: residentReg.user.id,
        approve: false,
      ),
      throwsA(isA<SocietyAccessException>()),
    );

    // Approved resident signs in directly using Resident Code
    final okCodeOutcome = state.loginWithResidentCode(
      residentCode: residentReg.user.residentCode!,
    );
    expect(okCodeOutcome.isAuthenticated, isTrue);
    expect(state.isApprovedResident, isTrue);

    // Rejected resident logging in with Resident Code gets rejected outcome with fetched details
    final rejectedCodeOutcome = state.loginWithResidentCode(
      residentCode: rejectedResidentReg.user.residentCode!,
    );
    expect(rejectedCodeOutcome.status, AuthStatus.rejected);
    expect(rejectedCodeOutcome.user?.id, rejectedResidentReg.user.id);
  });

  testWidgets(
      'SocietyRegisterScreen shows Building Admin message and allows adding/removing Committee Member Details',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(home: SocietyRegisterScreen()),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Silver Oak CHS');
    await tester.enterText(find.byType(TextFormField).at(2), '2');
    await tester.tap(find.text('Next: Administrator Account'));
    await tester.pumpAndSettle();

    expect(
      find.text(
          'You will automatically become the Building Admin of this building.'),
      findsOneWidget,
    );
    expect(find.text('Committee Member Details'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Rohan Verma');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'rohan@silveroak.in');
    await tester.enterText(find.byType(TextFormField).at(2), '9844000001');
    await tester.enterText(find.byType(TextFormField).at(3), 'Admin@123');
    await tester.enterText(find.byType(TextFormField).at(4), 'Admin@123');

    // Add 2 committee members, remove the second one, submit with the first
    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();
    expect(find.text('Committee Member #1'), findsOneWidget);
    expect(find.text('Committee Member #2'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.delete_outline_rounded).last);
    await tester.tap(find.byIcon(Icons.delete_outline_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Committee Member #2'), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(5), 'Neha Kulkarni');
    await tester.enterText(
        find.byType(TextFormField).at(6), 'neha@silveroak.in');
    await tester.enterText(find.byType(TextFormField).at(7), '9844000002');
    await tester.enterText(find.byType(TextFormField).at(8), 'A-301');
    await tester.enterText(find.byType(TextFormField).at(9), 'Secret@123');

    await tester.ensureVisible(find.text('Register Society'));
    await tester.tap(find.text('Register Society'));
    await tester.pumpAndSettle();

    expect(find.text('SOC001'), findsOneWidget);
    expect(
      find.textContaining('1 committee member(s) registered as Pending Approval'),
      findsOneWidget,
    );
    expect(state.isBuildingAdmin, isTrue);
    expect(state.pendingCommitteeApprovalsCount, 1);
  });

  testWidgets('LoginScreen supports Resident Code Login for pending resident',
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

    await tester.ensureVisible(find.text('Login with Resident Code'));
    await tester.tap(find.text('Login with Resident Code'));
    await tester.pumpAndSettle();

    expect(find.text('Resident Code Login'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'RES-AHCHS001-C604');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(PendingApprovalScreen), findsOneWidget);
    expect(find.text('RES-AHCHS001-C604'), findsOneWidget);
  });

  testWidgets(
      'MemberManagementScreen shows confirmation dialog on resident approval and enforces Committee vs Building Admin visibility',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = SocietyState();
    final created = state.registerSociety(
      societyName: 'Pine Crest CHS',
      adminName: 'Amit Joshi',
      adminEmail: 'amit@pinecrest.in',
      adminPhone: '9855000001',
      password: 'Password@123',
      committeeMembers: const [
        InitialCommitteeMemberDraft(
          name: 'Kavita Rao',
          email: 'kavita@pinecrest.in',
          phone: '9855000002',
          designation: 'Secretary',
          password: 'Password@123',
        ),
      ],
    );
    final pendingMember = created.committeeMembers.first;
    state.reviewCommitteeMember(memberId: pendingMember.id, approve: true);

    state.registerResident(
      name: 'Siddharth Menon',
      email: 'sid@pinecrest.in',
      phone: '9855000010',
      societyId: created.society.id,
      wing: 'Wing A',
      flatNumber: 'A-504',
      password: 'Password@123',
    );

    // Log in as non-admin approved committee member (Secretary)
    state.loginWithCredentials(
      identifier: 'kavita@pinecrest.in',
      password: 'Password@123',
    );
    expect(state.isCommittee, isTrue);
    expect(state.isBuildingAdmin, isFalse);

    await tester.pumpWidget(
      StateScope(
        state: state,
        child: const MaterialApp(home: MemberManagementScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Committee member CAN approve pending resident request via confirmation dialog
    expect(find.text('Siddharth Menon'), findsOneWidget);
    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    expect(find.text('Approve Resident Request'), findsOneWidget);
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Approve'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No Pending Resident Requests'), findsOneWidget);
    expect(state.pendingResidentsCount, 0);

    // Switch to Committee Requests tab -> regular committee member cannot approve/reject committee requests
    await tester.ensureVisible(find.text('Committee Requests (0)'));
    await tester.tap(find.text('Committee Requests (0)'));
    await tester.pumpAndSettle();
    expect(
      find.text(
          'Only the Building Admin can approve or reject committee member requests.'),
      findsOneWidget,
    );
  });
}
