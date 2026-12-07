import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class AccountsScreen extends StatefulWidget {
  final bool allowManagement;
  const AccountsScreen({super.key, this.allowManagement = false});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;
    final dues = canManage ? state.maintenanceDues : state.currentResidentDues;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tr('accounts_expenses')),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.skyLight,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(
                text: canManage
                    ? s.tr('all_flat_dues')
                    : s.tr('my_maintenance')),
            Tab(text: s.tr('society_ledger')),
          ],
        ),
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAddTransactionModal(context, s),
              icon: const Icon(Icons.add_rounded),
              label: Text(s.tr('add_entry')),
            )
          : null,
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.tr('society_corpus_balance'),
                  style: const TextStyle(
                      color: AppTheme.darkPrimary, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(state.societyBalance),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontHeading,
                    color: AppTheme.pureWhite,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _summaryPill(
                        s.tr('total_income'),
                        AppFormatters.currency(state.totalIncome),
                        AppTheme.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryPill(
                        s.tr('total_expenses'),
                        AppFormatters.currency(state.totalExpense),
                        AppTheme.warning,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: dues.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final due = dues[idx];
                    return AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: due.isPaid
                                  ? AppTheme.softSuccessColor(context)
                                  : AppTheme.softWarningColor(context),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              due.isPaid
                                  ? Icons.check_circle_rounded
                                  : Icons.receipt_long_rounded,
                              color: due.isPaid
                                  ? AppTheme.successTextColor(context)
                                  : AppTheme.warningTextColor(context),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${s.term(due.billingMonth)} • ${due.flatNumber}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.headingColor(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  due.isPaid
                                      ? '${due.residentName} • ${s.tr('receipt_prefix')} ${due.receiptNo ?? ''}'
                                      : '${due.residentName} • ${s.tr('due_prefix')} ${AppFormatters.shortDate(due.dueDate)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondaryColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppFormatters.currency(due.amount),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.headingColor(context),
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (!due.isPaid && !canManage)
                                FilledButton(
                                  onPressed: () {
                                    StateScope.read(context)
                                        .payMaintenanceDue(due.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${s.tr('payment_success')} ${due.billingMonth}',
                                        ),
                                      ),
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                  ),
                                  child: Text(s.tr('pay_now')),
                                )
                              else if (canManage)
                                InkWell(
                                  onTap: () => StateScope.read(context)
                                      .toggleDueStatus(due.id),
                                  child: StatusBadge(
                                    label: due.isPaid
                                        ? s.tr('paid_toggle')
                                        : s.tr('mark_paid'),
                                    textColor: due.isPaid
                                        ? AppTheme.success
                                        : AppTheme.warning,
                                    bgColor: due.isPaid
                                        ? AppTheme.softSuccessColor(context)
                                        : AppTheme.softWarningColor(context),
                                  ),
                                )
                              else
                                StatusBadge(
                                  label: s.tr('paid'),
                                  textColor: AppTheme.success,
                                  bgColor: AppTheme.softSuccessColor(context),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: state.transactions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final tx = state.transactions[idx];
                    final isIncome = tx.type == TransactionType.income;
                    return AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isIncome
                                  ? AppTheme.softSuccessColor(context)
                                  : AppTheme.softDangerColor(context),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isIncome
                                  ? Icons.arrow_downward_rounded
                                  : Icons.arrow_upward_rounded,
                              color: isIncome ? AppTheme.success : AppTheme.danger,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.dummy('${tx.id}.title', tx.title),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.headingColor(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.dummy('${tx.id}.desc', tx.description),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondaryColor(context),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${s.term(tx.category)} • ${AppFormatters.shortDate(tx.date)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMutedColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${isIncome ? '+' : '-'}${AppFormatters.currency(tx.amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isIncome ? AppTheme.success : AppTheme.danger,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryPill(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color:
                  accent == AppTheme.success ? AppTheme.skyLight : Colors.amberAccent,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddTransactionModal(BuildContext context, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String category = 'Maintenance';
    TransactionType type = TransactionType.expense;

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
                    s.tr('add_account_entry'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<TransactionType>(
                    segments: [
                      ButtonSegment(
                          value: TransactionType.income,
                          label: Text(s.txTypeLabel(TransactionType.income))),
                      ButtonSegment(
                          value: TransactionType.expense,
                          label: Text(s.txTypeLabel(TransactionType.expense))),
                    ],
                    selected: {type},
                    onSelectionChanged: (set) => setSheet(() => type = set.first),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('entry_title'), s),
                    decoration: InputDecoration(labelText: s.tr('entry_title')),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(labelText: s.tr('category')),
                    items: const [
                      'Maintenance',
                      'Security',
                      'Electricity',
                      'Lift AMC',
                      'Housekeeping',
                      'Amenities',
                      'Repairs',
                    ]
                        .map((c) => DropdownMenuItem(
                            value: c, child: Text(s.term(c))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        Validators.positiveNumber(v, s.tr('amount_rs'), s),
                    decoration: InputDecoration(labelText: s.tr('amount_rs')),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    validator: (v) => Validators.requiredField(
                        v, s.tr('description_vendor'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('description_vendor')),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      StateScope.read(context).addTransaction(
                        title: titleCtrl.text,
                        description: descCtrl.text,
                        category: category,
                        amount: double.parse(amountCtrl.text.trim()),
                        type: type,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.tr('ledger_saved'))),
                      );
                    },
                    child: Text(s.tr('save_entry')),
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
