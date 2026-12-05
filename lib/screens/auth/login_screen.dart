import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/dummy_data.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'forgot_password_screen.dart';
import 'language_selection_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.resident;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillDemoCredentials(UserRole role) {
    setState(() {
      _selectedRole = role;
      _emailController.text = role == UserRole.resident
          ? DummyData.demoResident.email
          : DummyData.demoCommittee.email;
      _passwordController.text = 'Society@123';
    });
  }

  void _submitLogin() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = StateScope.read(context);
    state.login(
      email: _emailController.text,
      role: _selectedRole,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('sign_in'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.tr('welcome_back'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.tr('login_subtitle'),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
                const SizedBox(height: 20),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.tr('login_as'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.headingColor(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: UserRole.values.map((role) {
                          final selected = _selectedRole == role;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: role == UserRole.resident ? 6 : 0,
                                left: role == UserRole.committee ? 6 : 0,
                              ),
                              child: InkWell(
                                onTap: () => setState(() => _selectedRole = role),
                                borderRadius: BorderRadius.circular(12),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppTheme.navyPrimary
                                        : AppTheme.elevatedColor(context),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? (AppTheme.isDark(context)
                                              ? AppTheme.skySecondary
                                              : AppTheme.navyPrimary)
                                          : AppTheme.borderColor(context),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        role == UserRole.resident
                                            ? Icons.home_rounded
                                            : Icons.admin_panel_settings_rounded,
                                        color: selected
                                            ? AppTheme.skyLight
                                            : AppTheme.textSecondaryColor(context),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        s.roleLabel(role),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? Colors.white
                                              : AppTheme.textPrimaryColor(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => Validators.email(v, s),
                        decoration: InputDecoration(
                          labelText: s.tr('email_address'),
                          hintText: 'e.g. aarav.sharma@azureheights.in',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        validator: (v) => Validators.password(v, s),
                        decoration: InputDecoration(
                          labelText: s.tr('password'),
                          hintText: s.tr('min_password'),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() => _obscurePassword = !_obscurePassword);
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: Text(
                            s.tr('forgot_password'),
                            style: const TextStyle(
                              color: AppTheme.skySecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        onPressed: _submitLogin,
                        child: Text('${s.tr('sign_in_as')} ${s.roleLabel(_selectedRole)}'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AppCard(
                  color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
                  borderColor: AppTheme.skyLight.withValues(alpha: 0.5),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.bolt_rounded,
                              color: AppTheme.accentColor(context), size: 18),
                          const SizedBox(width: 6),
                          Text(
                            s.tr('quick_demo_autofill'),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.headingColor(context),
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  _fillDemoCredentials(UserRole.resident),
                              child: Text(s.tr('demo_resident')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  _fillDemoCredentials(UserRole.committee),
                              child: Text(s.tr('demo_committee')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${s.tr('no_account')} ',
                      style: TextStyle(
                          color: AppTheme.textSecondaryColor(context)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                        );
                      },
                      child: Text(
                        s.tr('register'),
                        style: const TextStyle(
                          color: AppTheme.skySecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
