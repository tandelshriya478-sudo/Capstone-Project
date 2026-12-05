import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/society_model.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'pending_approval_screen.dart';
import 'society_register_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _codeFormKey = GlobalKey<FormState>();
  final _detailsFormKey = GlobalKey<FormState>();

  final _societyIdCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _wingCtrl = TextEditingController();
  final _flatCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  SocietyModel? _matchedSociety;
  String? _selectedWing;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _societyIdCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _wingCtrl.dispose();
    _flatCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifySocietyCode() async {
    if (!(_codeFormKey.currentState?.validate() ?? false)) return;
    final matched =
        await StateScope.read(context).findSocietyByIdAsync(_societyIdCtrl.text);
    if (!mounted) return;
    if (matched == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No registered society found for this Society ID'),
        ),
      );
      return;
    }

    setState(() {
      _matchedSociety = matched;
      _selectedWing = matched.wings.isNotEmpty ? matched.wings.first : null;
    });
  }

  void _changeSocietyCode() {
    setState(() {
      _matchedSociety = null;
      _selectedWing = null;
    });
  }

  Future<void> _submitRegister() async {
    if (!(_detailsFormKey.currentState?.validate() ?? false)) return;
    final society = _matchedSociety;
    if (society == null) return;

    final state = StateScope.read(context);
    final wingValue =
        society.wings.isNotEmpty ? _selectedWing : _wingCtrl.text.trim();

    try {
      final result = await state.registerResidentAsync(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        societyId: society.id,
        wing: wingValue,
        flatNumber: _flatCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => PendingApprovalScreen(
            user: result.user,
            society: result.society,
            justRegistered: true,
          ),
        ),
        (route) => false,
      );
    } on SocietyAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final society = _matchedSociety;

    return Scaffold(
      appBar: AppBar(title: const Text('Resident Registration')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: society == null
              ? _buildCodeStep(context)
              : _buildDetailsStep(context, society),
        ),
      ),
    );
  }

  Widget _buildCodeStep(BuildContext context) {
    return Form(
      key: _codeFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Enter Society Code',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.headingColor(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter the unique Society ID provided by your society committee to join your building.',
            style: TextStyle(
              fontSize: 13.5,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _societyIdCtrl,
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Society ID is required';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Society ID *',
                    hintText: 'e.g. AHCHS001 or GVCHS001',
                    prefixIcon: Icon(Icons.key_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _verifySocietyCode,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Verify & Continue'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _authFooterLinks(context),
        ],
      ),
    );
  }

  Widget _buildDetailsStep(BuildContext context, SocietyModel society) {
    final s = StateScope.of(context).strings;
    final wings = society.wings;

    return Form(
      key: _detailsFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
            borderColor: AppTheme.skyLight.withValues(alpha: 0.6),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.apartment_rounded,
                    color: AppTheme.accentColor(context)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        society.name,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.headingColor(context),
                        ),
                      ),
                      Text(
                        'Society ID: ${society.id}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.skySecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _changeSocietyCode,
                  child: Text(s.tr('change')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  validator: (v) =>
                      Validators.requiredField(v, s.tr('full_name'), s),
                  decoration: InputDecoration(
                    labelText: '${s.tr('full_name')} *',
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
                    labelText: '${s.tr('email_address')} *',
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
                    labelText: '${s.tr('mobile_number')} *',
                    hintText: '+91 98200 12345',
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                if (wings.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: _selectedWing,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Building / Wing',
                      prefixIcon: Icon(Icons.domain_rounded),
                    ),
                    items: wings
                        .map(
                          (w) => DropdownMenuItem(
                            value: w,
                            child: Text(w, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _selectedWing = val),
                  )
                else
                  TextFormField(
                    controller: _wingCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Building / Wing (Optional)',
                      hintText: 'e.g. Wing A',
                      prefixIcon: Icon(Icons.domain_rounded),
                    ),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _flatCtrl,
                  validator: (v) => Validators.requiredField(v, 'Flat Number', s),
                  decoration: const InputDecoration(
                    labelText: 'Flat Number *',
                    hintText: 'e.g. A-402',
                    prefixIcon: Icon(Icons.door_front_door_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  validator: (v) => Validators.password(v, s),
                  decoration: InputDecoration(
                    labelText: '${s.tr('password')} *',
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
                      return s.tr('confirm_password_required');
                    }
                    if (v != _passwordCtrl.text) {
                      return s.tr('passwords_mismatch');
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: '${s.tr('confirm_password')} *',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _submitRegister,
                  child: const Text('Submit Resident Registration'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _authFooterLinks(context),
        ],
      ),
    );
  }

  Widget _authFooterLinks(BuildContext context) {
    final s = StateScope.of(context).strings;
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${s.tr('already_registered')} ',
              style: TextStyle(color: AppTheme.textSecondaryColor(context)),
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
              'Registering a new society? Create Society',
              style: TextStyle(
                color: AppTheme.headingColor(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
