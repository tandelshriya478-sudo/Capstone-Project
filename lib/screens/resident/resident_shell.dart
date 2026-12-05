import 'package:material_ui/material_ui.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import '../shared/emergency_contacts_screen.dart';
import '../shared/profile_screen.dart';
import 'ai_assistant_screen.dart';
import 'ai_document_search_screen.dart';
import 'resident_complaints_screen.dart';
import 'resident_home_screen.dart';
import 'resident_services_screen.dart';

class ResidentShell extends StatefulWidget {
  const ResidentShell({super.key});

  @override
  State<ResidentShell> createState() => _ResidentShellState();
}

class _ResidentShellState extends State<ResidentShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    if (!state.isApprovedResident) {
      return Scaffold(
        appBar: AppBar(title: const Text('Access Restricted')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EmptyStateView(
                  icon: Icons.lock_outline_rounded,
                  title: 'Resident Access Restricted',
                  subtitle:
                      'Your account must be approved by your society committee before accessing the resident dashboard.',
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
      s.tr('app_name'),
      s.tr('title_complaints_tracking'),
      s.tr('title_ai_assistant'),
      s.tr('title_society_services'),
      s.tr('title_resident_profile'),
    ];

    final screens = [
      ResidentHomeScreen(onSwitchTab: (i) => setState(() => _tabIndex = i)),
      const ResidentComplaintsScreen(),
      const AiAssistantScreen(showAppBar: false),
      const ResidentServicesScreen(),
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
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: s.homeTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.report_problem_outlined),
            selectedIcon: const Icon(Icons.report_problem_rounded),
            label: s.complaintsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.smart_toy_outlined),
            selectedIcon: const Icon(Icons.smart_toy_rounded),
            label: s.aiHubTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: s.servicesTab,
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
