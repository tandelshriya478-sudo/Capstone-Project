import 'package:material_ui/material_ui.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/domestic_worker_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class DomesticWorkersScreen extends StatefulWidget {
  final bool allowManagement;
  const DomesticWorkersScreen({super.key, this.allowManagement = false});

  @override
  State<DomesticWorkersScreen> createState() => _DomesticWorkersScreenState();
}

class _DomesticWorkersScreenState extends State<DomesticWorkersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;

    final list = state.domesticWorkers.where((w) {
      if (_search.trim().isEmpty) return true;
      final q = _search.toLowerCase();
      return w.name.toLowerCase().contains(q) ||
          w.serviceType.toLowerCase().contains(q) ||
          w.passId.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('domestic_workers_passes'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRegisterWorkerModal(context, s),
        icon: const Icon(Icons.person_add_rounded),
        label: Text(s.tr('register_worker')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: s.tr('search_worker_hint'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyStateView(
                    icon: Icons.badge_outlined,
                    title: s.tr('no_domestic_workers'),
                    subtitle: s.tr('register_worker_sub'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final w = list[idx];
                      return AppCard(
                        onTap: () => _showWorkerLogsSheet(context, w, s),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppTheme.softSkyColor(context),
                                  foregroundColor: AppTheme.accentColor(context),
                                  child: Text(
                                    w.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${w.name} • ${s.term(w.serviceType)}',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.headingColor(context),
                                        ),
                                      ),
                                      Text(
                                        '${w.passId} • ${s.term(w.idProofType)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textSecondaryColor(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  label: w.isInsidePremises
                                      ? s.tr('inside')
                                      : s.tr('outside'),
                                  textColor: w.isInsidePremises
                                      ? AppTheme.success
                                      : AppTheme.textMutedColor(context),
                                  bgColor: w.isInsidePremises
                                      ? AppTheme.softSuccessColor(context)
                                      : AppTheme.borderColor(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge(
                                  label: w.isVerified
                                      ? s.tr('verified_pass')
                                      : s.tr('pending_verification'),
                                  textColor: w.isVerified
                                      ? AppTheme.skySecondary
                                      : AppTheme.warning,
                                  bgColor: w.isVerified
                                      ? AppTheme.softSkyColor(context)
                                      : AppTheme.softWarningColor(context),
                                  icon: w.isVerified
                                      ? Icons.verified_rounded
                                      : Icons.hourglass_top_rounded,
                                ),
                                StatusBadge(
                                  label:
                                      '${s.tr('flats_prefix')}: ${w.assignedFlats.join(', ')}',
                                  textColor: AppTheme.headingColor(context),
                                  bgColor: AppTheme.elevatedColor(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  '${s.tr('shift_prefix')}: ${w.shiftTiming}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMutedColor(context),
                                  ),
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () {
                                    StateScope.read(context)
                                        .toggleWorkerCheckInOut(w.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          w.isInsidePremises
                                              ? '${w.name} ${s.tr('checked_out')}'
                                              : '${w.name} ${s.tr('checked_in')}',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: Icon(
                                    w.isInsidePremises
                                        ? Icons.logout_rounded
                                        : Icons.login_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    w.isInsidePremises
                                        ? s.tr('log_exit')
                                        : s.tr('log_entry'),
                                  ),
                                ),
                              ],
                            ),
                            if (canManage) ...[
                              const Divider(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => StateScope.read(context)
                                        .toggleWorkerVerification(w.id),
                                    icon: const Icon(Icons.verified_user_outlined,
                                        size: 17),
                                    label: Text(w.isVerified
                                        ? s.tr('revoke_verify')
                                        : s.tr('approve_pass')),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppTheme.danger),
                                    onPressed: () => StateScope.read(context)
                                        .removeDomesticWorker(w.id),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showWorkerLogsSheet(
      BuildContext context, DomesticWorkerModel worker, AppStrings s) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${worker.name} • ${s.tr('gate_logs')} (${worker.passId})',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(sheetCtx),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${s.tr('phone')}: ${worker.phone} • ${s.tr('flats_prefix')}: ${worker.assignedFlats.join(', ')}',
              style: TextStyle(
                  fontSize: 13, color: AppTheme.textSecondaryColor(sheetCtx)),
            ),
            const SizedBox(height: 14),
            if (worker.logs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    s.tr('no_gate_logs'),
                    style: TextStyle(color: AppTheme.textMutedColor(sheetCtx)),
                  ),
                ),
              )
            else
              ...worker.logs.take(5).map(
                    (log) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        log.isEntry ? Icons.login_rounded : Icons.logout_rounded,
                        color: log.isEntry ? AppTheme.success : AppTheme.warning,
                      ),
                      title: Text(
                        log.isEntry
                            ? s.tr('entered_premises')
                            : s.tr('exited_premises'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('${log.gate} • ${log.timestampLabel}'),
                    ),
                  ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.tr('close')),
            ),
          ],
        ),
      ),
    );
  }

  void _showRegisterWorkerModal(BuildContext context, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final shiftCtrl = TextEditingController(text: '08:00 AM - 12:00 PM');
    String serviceType = 'House Maid';
    String idProof = 'Aadhaar Verified';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.tr('register_worker'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('worker_name'), s),
                    decoration: InputDecoration(labelText: s.tr('worker_name')),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: serviceType,
                    decoration: InputDecoration(labelText: s.tr('service_type')),
                    items: const [
                      'House Maid',
                      'Cook',
                      'Driver',
                      'Nanny',
                      'Car Cleaner',
                    ]
                        .map((item) => DropdownMenuItem(
                            value: item, child: Text(s.term(item))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => serviceType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    validator: (v) => Validators.phone(v, s),
                    decoration:
                        InputDecoration(labelText: s.tr('mobile_number')),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: shiftCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('working_hours'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('working_hours')),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: idProof,
                    decoration:
                        InputDecoration(labelText: s.tr('id_verification')),
                    items: const [
                      'Aadhaar Verified',
                      'Aadhaar + Police Verified',
                      'Pending ID Upload',
                    ]
                        .map((item) =>
                            DropdownMenuItem(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => idProof = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      StateScope.read(context).registerDomesticWorker(
                        name: nameCtrl.text,
                        serviceType: serviceType,
                        phone: phoneCtrl.text,
                        shiftTiming: shiftCtrl.text,
                        idProofType: idProof,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.tr('worker_registered')),
                        ),
                      );
                    },
                    child: Text(s.tr('register_gen_pass')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
