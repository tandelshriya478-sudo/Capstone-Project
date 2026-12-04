import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/property_listing_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class PropertiesScreen extends StatefulWidget {
  final bool allowManagement;
  const PropertiesScreen({super.key, this.allowManagement = false});

  @override
  State<PropertiesScreen> createState() => _PropertiesScreenState();
}

class _PropertiesScreenState extends State<PropertiesScreen> {
  ListingType? _filterType;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final canManage = widget.allowManagement || state.isCommittee;

    final listings = state.propertyListings.where((p) {
      if (!canManage && !p.isApproved) return false;
      if (_filterType == null) return true;
      return p.type == _filterType;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Flat Selling & Rental')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPropertyModal(context),
        icon: const Icon(Icons.add_home_rounded),
        label: const Text('Post Listing'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('All Listings'),
                  selected: _filterType == null,
                  onSelected: (_) => setState(() => _filterType = null),
                ),
                const SizedBox(width: 8),
                ...ListingType.values.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t.label),
                      selected: _filterType == t,
                      onSelected: (_) => setState(() => _filterType = t),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: listings.isEmpty
                ? const EmptyStateView(
                    icon: Icons.home_work_outlined,
                    title: 'No Property Listings',
                    subtitle: 'No approved flats match your selected filter.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: listings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final prop = listings[idx];
                      final isSale = prop.type == ListingType.sale;
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusBadge(
                                  label: prop.type.label,
                                  textColor: isSale
                                      ? AppTheme.navyPrimary
                                      : AppTheme.skySecondary,
                                  bgColor: isSale
                                      ? AppTheme.skySoft
                                      : AppTheme.infoSoft,
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(
                                  label: prop.isAvailable ? 'Available' : 'Closed',
                                  textColor: prop.isAvailable
                                      ? AppTheme.success
                                      : AppTheme.textMuted,
                                  bgColor: prop.isAvailable
                                      ? AppTheme.successSoft
                                      : AppTheme.borderLight,
                                ),
                                if (canManage && !prop.isApproved) ...[
                                  const SizedBox(width: 8),
                                  const StatusBadge(
                                    label: 'Pending Approval',
                                    textColor: AppTheme.warning,
                                    bgColor: AppTheme.warningSoft,
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  prop.priceDisplay,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${prop.flatNumber} (${prop.wing}) • ${prop.title}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${prop.bhk} • ${prop.areaSqFt} sq.ft • ${prop.furnishing}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.skySecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              prop.description,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Owner: ${prop.ownerName}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _showContactDialog(context, prop),
                                  icon: const Icon(Icons.call_outlined, size: 16),
                                  label: const Text('Contact'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                ),
                              ],
                            ),
                            if (canManage) ...[
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => StateScope.read(context)
                                        .togglePropertyApproval(prop.id),
                                    icon: Icon(prop.isApproved
                                        ? Icons.unpublished_outlined
                                        : Icons.verified_outlined),
                                    label: Text(
                                        prop.isApproved ? 'Unapprove' : 'Approve'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => StateScope.read(context)
                                        .togglePropertyAvailability(prop.id),
                                    icon: const Icon(Icons.swap_horiz_rounded),
                                    label: Text(prop.isAvailable
                                        ? 'Mark Closed'
                                        : 'Reopen'),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppTheme.danger),
                                    onPressed: () => StateScope.read(context)
                                        .deletePropertyListing(prop.id),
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

  void _showContactDialog(BuildContext context, PropertyListingModel prop) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Contact ${prop.ownerName}'),
        content: Text(
          'Flat: ${prop.flatNumber} (${prop.wing})\nPhone: ${prop.contactPhone}\n\nSociety office will also log your viewing inquiry.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Inquiry sent to ${prop.ownerName} (${prop.contactPhone})'),
                ),
              );
            },
            child: const Text('Request Callback'),
          ),
        ],
      ),
    );
  }

  void _showAddPropertyModal(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final state = StateScope.read(context);
    final flatCtrl = TextEditingController(text: state.currentUser?.flatNumber ?? '');
    final titleCtrl = TextEditingController();
    final areaCtrl = TextEditingController(text: '1150');
    final priceCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String wing = state.currentUser?.wing ?? 'Wing A';
    String bhk = '2 BHK';
    String furnishing = 'Semi-Furnished';
    ListingType type = ListingType.rent;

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
                    'Post Flat for Sale / Rent',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ListingType>(
                    segments: const [
                      ButtonSegment(value: ListingType.rent, label: Text('For Rent')),
                      ButtonSegment(value: ListingType.sale, label: Text('For Sale')),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setSheet(() => type = s.first),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: flatCtrl,
                          validator: (v) => Validators.requiredField(v, 'Flat No'),
                          decoration: const InputDecoration(labelText: 'Flat Number'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: wing,
                          decoration: const InputDecoration(labelText: 'Wing'),
                          items: const ['Wing A', 'Wing B', 'Wing C']
                              .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheet(() => wing = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) => Validators.requiredField(v, 'Listing Title'),
                    decoration: const InputDecoration(
                      labelText: 'Headline',
                      hintText: 'e.g. Spacious 2 BHK with Balcony',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: bhk,
                          decoration: const InputDecoration(labelText: 'Config'),
                          items: const ['1 BHK', '2 BHK', '3 BHK', '4 BHK']
                              .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheet(() => bhk = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: areaCtrl,
                          keyboardType: TextInputType.number,
                          validator: (v) => Validators.positiveNumber(v, 'Area'),
                          decoration: const InputDecoration(labelText: 'Area (sq.ft)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: priceCtrl,
                    validator: (v) => Validators.requiredField(v, 'Price / Rent'),
                    decoration: InputDecoration(
                      labelText:
                          type == ListingType.sale ? 'Expected Price' : 'Monthly Rent',
                      hintText: type == ListingType.sale
                          ? 'e.g. Rs. 1.15 Cr'
                          : 'e.g. Rs. 36,000 / month',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: furnishing,
                    decoration: const InputDecoration(labelText: 'Furnishing'),
                    items: const [
                      'Unfurnished',
                      'Semi-Furnished',
                      'Fully Furnished',
                    ].map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => furnishing = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    validator: (v) => Validators.requiredField(v, 'Description'),
                    decoration: const InputDecoration(labelText: 'Flat Highlights'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      state.addPropertyListing(
                        flatNumber: flatCtrl.text,
                        wing: wing,
                        title: titleCtrl.text,
                        type: type,
                        bhk: bhk,
                        areaSqFt: int.tryParse(areaCtrl.text.trim()) ?? 1100,
                        priceDisplay: priceCtrl.text,
                        furnishing: furnishing,
                        description: descCtrl.text,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            state.isCommittee
                                ? 'Listing published!'
                                : 'Listing submitted for committee approval!',
                          ),
                        ),
                      );
                    },
                    child: const Text('Submit Listing'),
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
