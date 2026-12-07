import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/dummy_data.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'auth_status_screen.dart';
import 'auth_widgets.dart';
import 'committee_register_screen.dart';
import 'forgot_password_screen.dart';
import 'language_selection_screen.dart';
import 'pending_approval_screen.dart';
import 'register_screen.dart';
import 'society_register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isSubmitting = false;
  bool _initialized = false;
  String? _authError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final state = StateScope.read(context);
      _rememberMe = state.rememberMe;
      if (state.rememberedIdentifier != null &&
          state.rememberedIdentifier!.isNotEmpty) {
        _identifierController.text = state.rememberedIdentifier!;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillDemoCredentials(UserRole role) {
    setState(() {
      _authError = null;
      _identifierController.text = role == UserRole.resident
          ? DummyData.demoResident.email
          : DummyData.demoCommittee.email;
      _passwordController.text = 'Society@123';
    });
  }

  Future<void> _submitLogin() async {
    setState(() => _authError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    final state = StateScope.read(context);
    final outcome = await state.loginWithCredentialsAsync(
      identifier: _identifierController.text,
      password: _passwordController.text,
      rememberMe: _rememberMe,
    );
    if (!mounted) return;

    setState(() => _isSubmitting = false);

    switch (outcome.status) {
      case AuthStatus.authenticated:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
        );
        break;
      case AuthStatus.pendingApproval:
        final user = outcome.user!;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthStatusScreen(
              type: AuthStatusType.pendingApproval,
              user: user,
              society: outcome.society,
              isCommitteeApplicant: user.isCommitteeApplicant,
            ),
          ),
        );
        break;
      case AuthStatus.rejected:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthStatusScreen(
              type: AuthStatusType.registrationRejected,
              user: outcome.user,
              society: outcome.society,
              customMessage: outcome.message,
            ),
          ),
        );
        break;
      case AuthStatus.invalidCredentials:
        setState(() {
          _authError = outcome.message ?? 'Invalid credentials.';
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tr('sign_in')),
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
        ],
      ),
      body: AuthResponsiveContainer(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthBrandingHeader(compact: true),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.tr('welcome_back'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sign in with your registered email or mobile number. Access is routed automatically by your assigned role.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _identifierController,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => Validators.emailOrPhone(v, s),
                      decoration: const InputDecoration(
                        labelText: 'Email or Mobile Number',
                        hintText: 'e.g. aarav.sharma@azureheights.in or 9820451234',
                        prefixIcon: Icon(Icons.person_outline_rounded),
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
                            setState(
                                () => _obscurePassword = !_obscurePassword);
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () =>
                                setState(() => _rememberMe = !_rememberMe),
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: _rememberMe,
                                  onChanged: (val) => setState(
                                      () => _rememberMe = val ?? false),
                                  visualDensity: VisualDensity.compact,
                                ),
                                Flexible(
                                  child: Text(
                                    'Remember Me',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          AppTheme.textSecondaryColor(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: Text(
                            s.tr('forgot_password'),
                            style: TextStyle(
                              color: AppTheme.accentColor(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_authError != null) ...[
                      const SizedBox(height: 8),
                      AppAlertBanner(
                        message: _authError!,
                        variant: AppAlertVariant.error,
                      ),
                    ],
                    const SizedBox(height: 12),
                    AuthLoadingButton(
                      isLoading: _isSubmitting,
                      onPressed: _submitLogin,
                      label: s.tr('sign_in'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : _showResidentCodeLoginDialog,
                      icon: const Icon(Icons.badge_outlined, size: 18),
                      label: const Text('Login with Resident Code'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'New to Society Management App?',
                      style: AppTheme.headingStyle(
                        context,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose how you want to get started:',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _registrationOption(
                      context: context,
                      icon: Icons.home_outlined,
                      title: 'Join as Resident',
                      subtitle: 'Register with your Society ID and flat number',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const RegisterScreen()),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _registrationOption(
                      context: context,
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Join as Committee Member',
                      subtitle: 'Requires Society ID & Committee Invitation Code',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const CommitteeRegisterScreen()),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _registrationOption(
                      context: context,
                      icon: Icons.apartment_rounded,
                      title: 'Register a New Society',
                      subtitle: 'Create a society workspace & Society ID',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const SocietyRegisterScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _registrationOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppTheme.elevatedColor(context),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.softSkyColor(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    Icon(icon, size: 20, color: AppTheme.accentColor(context)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppTheme.textMutedColor(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showResidentCodeLoginDialog() async {
    final codeKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    String? dialogError;
    bool isChecking = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Resident Code Login'),
          content: Form(
            key: codeKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Enter your Resident Code to fetch your registered details, view approval status, or access your Resident Dashboard.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) =>
                      Validators.requiredField(v, 'Resident Code'),
                  decoration: const InputDecoration(
                    labelText: 'Resident Code *',
                    hintText: 'e.g. RES-AHCHS001-A402',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                if (isChecking) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  AppAlertBanner(
                    message: dialogError!,
                    variant: AppAlertVariant.error,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isChecking ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isChecking
                  ? null
                  : () async {
                      if (!(codeKey.currentState?.validate() ?? false)) return;
                      setDlg(() {
                        dialogError = null;
                        isChecking = true;
                      });
                      final outcome = await StateScope.read(context)
                          .loginWithResidentCodeAsync(
                        residentCode: codeCtrl.text,
                      );
                      if (!ctx.mounted || !mounted) return;
                      setDlg(() => isChecking = false);

                      switch (outcome.status) {
                        case AuthStatus.authenticated:
                          Navigator.pop(ctx);
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const LanguageSelectionScreen(),
                            ),
                          );
                          break;
                        case AuthStatus.pendingApproval:
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PendingApprovalScreen(
                                user: outcome.user!,
                                society: outcome.society!,
                              ),
                            ),
                          );
                          break;
                        case AuthStatus.rejected:
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AuthStatusScreen(
                                type: AuthStatusType.registrationRejected,
                                user: outcome.user,
                                society: outcome.society,
                                customMessage: outcome.message,
                              ),
                            ),
                          );
                          break;
                        case AuthStatus.invalidCredentials:
                          setDlg(() {
                            dialogError = outcome.message ??
                                'Resident Code not found.';
                          });
                          break;
                      }
                    },
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
