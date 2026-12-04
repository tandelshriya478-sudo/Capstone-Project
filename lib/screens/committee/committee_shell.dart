import 'package:material_ui/material_ui.dart';
import '../../services/state_scope.dart';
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

  static const _titles = [
    'Committee Overview',
    'Complaint Triage',
    'Society Operations',
    'Complaint Analytics',
    'Committee Profile',
  ];

  @override
  Widget build(BuildContext context) {
    final strings = StateScope.of(context).strings;
    final screens = [
      CommitteeHomeScreen(onSwitchTab: (i) => setState(() => _tabIndex = i)),
      const CommitteeComplaintsScreen(),
      const CommitteeOperationsScreen(),
      const CommitteeAnalyticsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tabIndex]),
        actions: [
          IconButton(
            tooltip: 'AI Document Search',
            icon: const Icon(Icons.manage_search_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiDocumentSearchScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Emergency Contacts',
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
            label: strings.overviewTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_late_outlined),
            selectedIcon: const Icon(Icons.assignment_late_rounded),
            label: strings.complaintsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune_rounded),
            label: strings.operationsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart_rounded),
            label: strings.analyticsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: strings.profileTab,
          ),
        ],
      ),
    );
  }
}
