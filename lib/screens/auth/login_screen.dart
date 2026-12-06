import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/dummy_data.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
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
  String? _authError;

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

    final state = StateScope.read(context);
    final outcome = await state.loginWithCredentialsAsync(
      identifier: _identifierController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;

    switch (outcome.status) {
      case AuthStatus.authenticated:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
        );
        break;
      case AuthStatus.pendingApproval:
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
      case AuthStatus.invalidCredentials:
        setState(() {
          _authError = outcome.message ?? 'Invalid credentials.';
        });
        break;
    }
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
                  'Sign in with your registered email or mobile number. You will be redirected to your assigned society portal.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
                const SizedBox(height: 20),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                      if (_authError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.isDark(context)
                                ? AppTheme.darkDangerSoft
                                : AppTheme.dangerSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppTheme.danger,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _authError!,
                                  style: const TextStyle(
                                    color: AppTheme.danger,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                        child: Text(s.tr('sign_in')),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _showResidentCodeLoginDialog,
                        icon: const Icon(Icons.qr_code_rounded, size: 18),
                        label: const Text('Login with Resident Code'),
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
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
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
                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => const SocietyRegisterScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'Register a New Society',
                      style: TextStyle(
                        color: AppTheme.headingColor(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showResidentCodeLoginDialog() async {
    final codeKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    String? dialogError;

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
                  'Enter your Resident Code to fetch your details, submit an approval request, or access your Resident Dashboard.',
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
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      color: AppTheme.danger,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!(codeKey.currentState?.validate() ?? false)) return;
                final outcome = await StateScope.read(context)
                    .loginWithResidentCodeAsync(residentCode: codeCtrl.text);
                if (!ctx.mounted || !mounted) return;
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
                  case AuthStatus.invalidCredentials:
                    setDlg(() {
                      dialogError =
                          outcome.message ?? 'Invalid Resident Code.';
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
