import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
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
    final canManage = widget.allowManagement || state.isCommittee;
    final dues = canManage ? state.maintenanceDues : state.currentResidentDues;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts & Expenses'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.skyLight,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: canManage ? 'All Flat Dues' : 'My Maintenance'),
            const Tab(text: 'Society Ledger'),
          ],
        ),
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAddTransactionModal(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Entry'),
            )
          : null,
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navyDark, AppTheme.navyPrimary],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Society Corpus & Reserve Balance',
                  style: TextStyle(color: AppTheme.skyLight, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(state.societyBalance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _summaryPill(
                        'Total Income',
                        AppFormatters.currency(state.totalIncome),
                        AppTheme.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryPill(
                        'Total Expenses',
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
                // Tab 1: Maintenance Dues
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
                                  ? AppTheme.successSoft
                                  : AppTheme.warningSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              due.isPaid
                                  ? Icons.check_circle_rounded
                                  : Icons.receipt_long_rounded,
                              color: due.isPaid ? AppTheme.success : AppTheme.warning,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${due.billingMonth} • ${due.flatNumber}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  due.isPaid
                                      ? '${due.residentName} • Receipt ${due.receiptNo ?? ''}'
                                      : '${due.residentName} • Due ${AppFormatters.shortDate(due.dueDate)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navyPrimary,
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
                                          'Payment successful for ${due.billingMonth}!',
                                        ),
                                      ),
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                  ),
                                  child: const Text('Pay Now'),
                                )
                              else if (canManage)
                                InkWell(
                                  onTap: () => StateScope.read(context)
                                      .toggleDueStatus(due.id),
                                  child: StatusBadge(
                                    label: due.isPaid ? 'Paid (Toggle)' : 'Mark Paid',
                                    textColor: due.isPaid
                                        ? AppTheme.success
                                        : AppTheme.warning,
                                    bgColor: due.isPaid
                                        ? AppTheme.successSoft
                                        : AppTheme.warningSoft,
                                  ),
                                )
                              else
                                const StatusBadge(
                                  label: 'Paid',
                                  textColor: AppTheme.success,
                                  bgColor: AppTheme.successSoft,
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Tab 2: Society Ledger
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
                                  ? AppTheme.successSoft
                                  : AppTheme.dangerSoft,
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
                                  tx.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tx.description,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${tx.category} • ${AppFormatters.shortDate(tx.date)}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMuted,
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
              color: accent == AppTheme.success ? AppTheme.skyLight : Colors.amberAccent,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddTransactionModal(BuildContext context) {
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
                  const Text(
                    'Add Society Account Entry',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<TransactionType>(
                    segments: const [
                      ButtonSegment(
                          value: TransactionType.income, label: Text('Income')),
                      ButtonSegment(
                          value: TransactionType.expense, label: Text('Expense')),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setSheet(() => type = s.first),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) => Validators.requiredField(v, 'Title'),
                    decoration: const InputDecoration(labelText: 'Entry Title'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const [
                      'Maintenance',
                      'Security',
                      'Electricity',
                      'Lift AMC',
                      'Housekeeping',
                      'Amenities',
                      'Repairs',
                    ].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    validator: (v) => Validators.positiveNumber(v, 'Amount'),
                    decoration: const InputDecoration(labelText: 'Amount (Rs.)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    validator: (v) => Validators.requiredField(v, 'Description'),
                    decoration: const InputDecoration(labelText: 'Description / Vendor'),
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
                        const SnackBar(content: Text('Ledger entry recorded!')),
                      );
                    },
                    child: const Text('Save Entry'),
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
