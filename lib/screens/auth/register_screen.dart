import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/society_model.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'auth_status_screen.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  final _societyIdCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _wingCtrl = TextEditingController();
  final _flatCtrl = TextEditingController();

  int _currentStep = 0;
  SocietyModel? _verifiedSociety;
  String? _selectedWing;
  OwnershipStatus _ownershipStatus = OwnershipStatus.owner;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;

  static const _stepLabels = [
    'Society Details',
    'Personal Details',
    'Flat Details',
    'Review & Submit',
  ];

  @override
  void dispose() {
    _societyIdCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _wingCtrl.dispose();
    _flatCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifySocietyStep() async {
    if (!(_step1Key.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    final society =
        StateScope.read(context).findSocietyById(_societyIdCtrl.text);
    setState(() => _isSubmitting = false);

    if (society == null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const AuthStatusScreen(
            type: AuthStatusType.invalidSocietyId,
          ),
        ),
      );
      return;
    }

    setState(() {
      _verifiedSociety = society;
      _selectedWing = society.wings.isNotEmpty ? society.wings.first : null;
      _currentStep = 1;
    });
  }

  void _nextFromStep2() {
    if (!(_step2Key.currentState?.validate() ?? false)) return;
    setState(() => _currentStep = 2);
  }

  void _nextFromStep3() {
    if (!(_step3Key.currentState?.validate() ?? false)) return;
    setState(() => _currentStep = 3);
  }

  String get _resolvedWing {
    final society = _verifiedSociety;
    if (society != null && society.wings.isNotEmpty) {
      return _selectedWing ?? society.wings.first;
    }
    return _wingCtrl.text.trim().isEmpty ? 'N/A' : _wingCtrl.text.trim();
  }

  Future<void> _submitRegistration() async {
    final society = _verifiedSociety;
    if (society == null) return;

    setState(() => _isSubmitting = true);
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    try {
      final result = StateScope.read(context).registerResident(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        societyId: society.id,
        wing: _resolvedWing,
        flatNumber: _flatCtrl.text,
        ownershipStatus: _ownershipStatus,
        password: _passwordCtrl.text,
      );

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => AuthStatusScreen(
            type: AuthStatusType.registrationSubmitted,
            user: result.user,
            society: result.society,
          ),
        ),
        (route) => false,
      );
    } on SocietyAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      if (e.code == SocietyAuthErrorCode.accountAlreadyExists) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthStatusScreen(
              type: AuthStatusType.accountAlreadyExists,
              customMessage: e.message,
            ),
          ),
        );
      } else if (e.code == SocietyAuthErrorCode.invalidSocietyId) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AuthStatusScreen(
              type: AuthStatusType.invalidSocietyId,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    return Scaffold(
      appBar: AppBar(title: const Text('Join as Resident')),
      body: AuthResponsiveContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthStepProgress(
              stepLabels: _stepLabels,
              currentStep: _currentStep,
            ),
            const SizedBox(height: 16),
            if (_currentStep == 0) _buildStep1(context),
            if (_currentStep == 1) _buildStep2(context, s),
            if (_currentStep == 2) _buildStep3(context),
            if (_currentStep == 3) _buildStep4(context),
            const SizedBox(height: 14),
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
          ],
        ),
      ),
    );
  }

  Widget _buildStep1(BuildContext context) {
    final matchedPreview =
        StateScope.of(context).findSocietyById(_societyIdCtrl.text);

    return Form(
      key: _step1Key,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Verify Your Society',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Enter the Society ID shared by your housing society committee.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondaryColor(context),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _societyIdCtrl,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              validator: (v) => Validators.requiredField(v, 'Society ID'),
              decoration: const InputDecoration(
                labelText: 'Society ID *',
                hintText: 'e.g. AHCHS001 or GVCHS001',
                prefixIcon: Icon(Icons.key_rounded),
              ),
            ),
            if (matchedPreview != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.softSuccessColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: AppTheme.success,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            matchedPreview.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.headingColor(context),
                              fontSize: 13.5,
                            ),
                          ),
                          if (matchedPreview.address != null)
                            Text(
                              matchedPreview.address!,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondaryColor(context),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            AuthLoadingButton(
              isLoading: _isSubmitting,
              onPressed: _verifySocietyStep,
              icon: Icons.verified_outlined,
              label: 'Verify Society & Continue',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2(BuildContext context, dynamic s) {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _verifiedSocietyBanner(context),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  obscureText: _obscureConfirm,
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
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => _obscureConfirm = !_obscureConfirm);
                      },
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => setState(() => _currentStep = 0),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _nextFromStep2,
                        child: const Text('Next: Flat Details'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(BuildContext context) {
    final wings = _verifiedSociety?.wings ?? const [];

    return Form(
      key: _step3Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _verifiedSocietyBanner(context),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                  validator: (v) => Validators.requiredField(v, 'Flat Number'),
                  decoration: const InputDecoration(
                    labelText: 'Flat Number *',
                    hintText: 'e.g. A-402',
                    prefixIcon: Icon(Icons.door_front_door_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ownership Status',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<OwnershipStatus>(
                  segments: const [
                    ButtonSegment(
                      value: OwnershipStatus.owner,
                      icon: Icon(Icons.home_rounded),
                      label: Text('Owner'),
                    ),
                    ButtonSegment(
                      value: OwnershipStatus.tenant,
                      icon: Icon(Icons.badge_outlined),
                      label: Text('Tenant'),
                    ),
                  ],
                  selected: {_ownershipStatus},
                  onSelectionChanged: (set) {
                    setState(() => _ownershipStatus = set.first);
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => setState(() => _currentStep = 1),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _nextFromStep3,
                        child: const Text('Review & Submit'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep4(BuildContext context) {
    final society = _verifiedSociety;
    if (society == null) return const SizedBox.shrink();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Review Your Registration',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.headingColor(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Confirm your details before submitting for committee approval.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.elevatedColor(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Column(
              children: [
                _reviewRow(context, 'Society', '${society.name} (${society.id})'),
                _reviewRow(context, 'Full Name', _nameCtrl.text.trim()),
                _reviewRow(context, 'Email', _emailCtrl.text.trim()),
                _reviewRow(context, 'Mobile', _phoneCtrl.text.trim()),
                _reviewRow(context, 'Wing', _resolvedWing),
                _reviewRow(
                    context, 'Flat Number', _flatCtrl.text.trim().toUpperCase()),
                _reviewRow(context, 'Ownership', _ownershipStatus.label),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              OutlinedButton(
                onPressed:
                    _isSubmitting ? null : () => setState(() => _currentStep = 2),
                child: const Text('Back'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AuthLoadingButton(
                  isLoading: _isSubmitting,
                  onPressed: _submitRegistration,
                  icon: Icons.send_rounded,
                  label: 'Submit Registration',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verifiedSocietyBanner(BuildContext context) {
    final society = _verifiedSociety;
    if (society == null) return const SizedBox.shrink();

    return AppCard(
      color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
      borderColor: AppTheme.skyLight.withValues(alpha: 0.6),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(Icons.apartment_rounded, color: AppTheme.accentColor(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  society.name,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                Text(
                  'Society ID: ${society.id}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.skySecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _currentStep = 0;
              _verifiedSociety = null;
            }),
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  Widget _reviewRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondaryColor(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.headingColor(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
