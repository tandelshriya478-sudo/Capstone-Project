import 'package:material_ui/material_ui.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import '../resident/ai_document_search_screen.dart';
import '../shared/emergency_contacts_screen.dart';
import '../shared/profile_screen.dart';
import 'committee_analytics_screen.dart';
import 'committee_complaints_screen.dart';
import 'committee_home_screen.dart';
import 'committee_operations_screen.dart';

class CommitteeShell extends StatefulWidget {
  const CommitteeShell({super.key});

  @override
  State<CommitteeShell> createState() => _CommitteeShellState();
}

class _CommitteeShellState extends State<CommitteeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    if (!state.isCommittee) {
      return Scaffold(
        appBar: AppBar(title: const Text('Access Denied')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EmptyStateView(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Committee Authorization Required',
                  subtitle:
                      'Only authorized committee members can access this dashboard.',
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    state.logout();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (r) => false,
                    );
                  },
                  child: const Text('Back to Sign In'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final titles = [
      s.tr('title_committee_overview'),
      s.tr('title_complaint_triage'),
      s.tr('title_society_operations'),
      s.tr('title_complaint_analytics'),
      s.tr('title_committee_profile'),
    ];

    final screens = [
      CommitteeHomeScreen(onSwitchTab: (i) => setState(() => _tabIndex = i)),
      const CommitteeComplaintsScreen(),
      const CommitteeOperationsScreen(),
      const CommitteeAnalyticsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        actions: [
          IconButton(
            tooltip: s.tr('dark_mode'),
            icon: Icon(
              state.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            onPressed: state.toggleDarkMode,
          ),
          IconButton(
            tooltip: s.tr('ai_doc_search'),
            icon: const Icon(Icons.manage_search_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiDocumentSearchScreen()),
              );
            },
          ),
          IconButton(
            tooltip: s.tr('emergency_contacts'),
            icon: const Icon(Icons.emergency_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EmergencyContactsScreen()),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(index: _tabIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: s.overviewTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_late_outlined),
            selectedIcon: const Icon(Icons.assignment_late_rounded),
            label: s.complaintsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune_rounded),
            label: s.operationsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart_rounded),
            label: s.analyticsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: s.profileTab,
          ),
        ],
      ),
    );
  }
}
