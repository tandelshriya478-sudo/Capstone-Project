import 'package:material_ui/material_ui.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/splash_screen.dart';
import 'services/society_state.dart';
import 'services/state_scope.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
