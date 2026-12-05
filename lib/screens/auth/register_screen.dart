import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'language_selection_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _flatCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  UserRole _role = UserRole.resident;
  String _selectedWing = 'Wing A';
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _flatCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submitRegister() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = StateScope.read(context);
    state.register(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      phone: _phoneCtrl.text,
      flatNumber: _flatCtrl.text,
      wing: _selectedWing,
      role: _role,
    );

    final s = state.strings;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${s.tr('account_created')} ${s.tr('app_name')}'),
      ),
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('create_account'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.tr('join_society'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.tr('register_subtitle'),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
                const SizedBox(height: 18),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.tr('select_role'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.headingColor(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<UserRole>(
                        segments: [
                          ButtonSegment(
                            value: UserRole.resident,
                            icon: const Icon(Icons.home_outlined),
                            label: Text(s.tr('role_resident')),
                          ),
                          ButtonSegment(
                            value: UserRole.committee,
                            icon: const Icon(Icons.verified_user_outlined),
                            label: Text(s.tr('role_committee')),
                          ),
                        ],
                        selected: {_role},
                        onSelectionChanged: (set) {
                          setState(() => _role = set.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameCtrl,
                        validator: (v) =>
                            Validators.requiredField(v, s.tr('full_name'), s),
                        decoration: InputDecoration(
                          labelText: s.tr('full_name'),
                          hintText: 'e.g. Aarav Sharma',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => Validators.email(v, s),
                        decoration: InputDecoration(
                          labelText: s.tr('email_address'),
                          hintText: 'e.g. name@example.com',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        validator: (v) => Validators.phone(v, s),
                        decoration: InputDecoration(
                          labelText: s.tr('mobile_number'),
                          hintText: '+91 98200 12345',
                          prefixIcon: const Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedWing,
                              decoration: InputDecoration(
                                labelText: s.tr('wing'),
                                prefixIcon: const Icon(Icons.domain_rounded),
                              ),
                              items: const ['Wing A', 'Wing B', 'Wing C']
                                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedWing = val);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _flatCtrl,
                              validator: (v) =>
                                  Validators.requiredField(v, s.tr('flat_number'), s),
                              decoration: InputDecoration(
                                labelText: s.tr('flat_number'),
                                hintText: 'e.g. A-402',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        validator: (v) => Validators.password(v, s),
                        decoration: InputDecoration(
                          labelText: s.tr('password'),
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
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmCtrl,
                        obscureText: _obscurePassword,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return s.tr('confirm_password_req');
                          }
                          if (v != _passwordCtrl.text) {
                            return s.tr('passwords_mismatch');
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          labelText: s.tr('confirm_password'),
                          prefixIcon: const Icon(Icons.lock_reset_rounded),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _submitRegister,
                        child: Text('${s.tr('register_as')} ${s.roleLabel(_role)}'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${s.tr('already_registered')} ',
                      style: TextStyle(
                          color: AppTheme.textSecondaryColor(context)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      child: Text(
                        s.tr('sign_in'),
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
