import 'package:material_ui/material_ui.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/splash_screen.dart';
import 'services/firebase_sync_service.dart';
import 'services/society_state.dart';
import 'services/state_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseSyncService.tryInitialize();
  runApp(const SocietyAiApp());
}

class SocietyAiApp extends StatefulWidget {
  const SocietyAiApp({super.key});

  @override
  State<SocietyAiApp> createState() => _SocietyAiAppState();
}

class _SocietyAiAppState extends State<SocietyAiApp> {
  final SocietyState _societyState = SocietyState();

  @override
  void dispose() {
    _societyState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StateScope(
      state: _societyState,
      child: AnimatedBuilder(
        animation: _societyState,
        builder: (context, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: _societyState.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
