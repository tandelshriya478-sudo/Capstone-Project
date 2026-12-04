import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../services/state_scope.dart';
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

  static const _titles = [
    AppConstants.appName,
    'Complaints & Tracking',
    'AI Society Assistant',
    'Society Services',
    'Resident Profile',
  ];

  @override
  Widget build(BuildContext context) {
    final strings = StateScope.of(context).strings;
    final screens = [
      ResidentHomeScreen(onSwitchTab: (i) => setState(() => _tabIndex = i)),
      const ResidentComplaintsScreen(),
      const AiAssistantScreen(showAppBar: false),
      const ResidentServicesScreen(),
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
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: strings.homeTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.report_problem_outlined),
            selectedIcon: const Icon(Icons.report_problem_rounded),
            label: strings.complaintsTab,
          ),
          const NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy_rounded),
            label: 'AI Hub',
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: strings.servicesTab,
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
