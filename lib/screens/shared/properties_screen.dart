import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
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
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;

    final listings = state.propertyListings.where((p) {
      if (!canManage && !p.isApproved) return false;
      if (_filterType == null) return true;
      return p.type == _filterType;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('flat_selling_rental'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPropertyModal(context, s),
        icon: const Icon(Icons.add_home_rounded),
        label: Text(s.tr('post_listing')),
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
                  label: Text(s.tr('all_listings')),
                  selected: _filterType == null,
                  onSelected: (_) => setState(() => _filterType = null),
                ),
                const SizedBox(width: 8),
                ...ListingType.values.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.listingTypeLabel(t)),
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
                ? EmptyStateView(
                    icon: Icons.home_work_outlined,
                    title: s.tr('no_property_listings'),
                    subtitle: s.tr('no_approved_flats'),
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
                                  label: s.listingTypeLabel(prop.type),
                                  textColor: isSale
                                      ? AppTheme.accentColor(context)
                                      : AppTheme.skySecondary,
                                  bgColor: isSale
                                      ? AppTheme.softSkyColor(context)
                                      : AppTheme.softInfoColor(context),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(
                                  label: prop.isAvailable
                                      ? s.tr('available')
                                      : s.tr('closed'),
                                  textColor: prop.isAvailable
                                      ? AppTheme.success
                                      : AppTheme.textMutedColor(context),
                                  bgColor: prop.isAvailable
                                      ? AppTheme.softSuccessColor(context)
                                      : AppTheme.borderColor(context),
                                ),
                                if (canManage && !prop.isApproved) ...[
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: s.tr('pending_approval'),
                                    textColor: AppTheme.warning,
                                    bgColor: AppTheme.softWarningColor(context),
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  s.dummy('${prop.id}.price', prop.priceDisplay),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.headingColor(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${prop.flatNumber} (${prop.wing}) • ${s.dummy('${prop.id}.title', prop.title)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.headingColor(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${prop.bhk} • ${prop.areaSqFt} sq.ft • ${s.term(prop.furnishing)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.skySecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.dummy('${prop.id}.desc', prop.description),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondaryColor(context),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${s.tr('owner_prefix')}: ${prop.ownerName}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textMutedColor(context),
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _showContactDialog(context, prop, s),
                                  icon: const Icon(Icons.call_outlined, size: 16),
                                  label: Text(s.tr('contact')),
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
                                    label: Text(prop.isApproved
                                        ? s.tr('unapprove')
                                        : s.tr('approve')),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => StateScope.read(context)
                                        .togglePropertyAvailability(prop.id),
                                    icon: const Icon(Icons.swap_horiz_rounded),
                                    label: Text(prop.isAvailable
                                        ? s.tr('mark_closed')
                                        : s.tr('reopen')),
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

  void _showContactDialog(
      BuildContext context, PropertyListingModel prop, AppStrings s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${s.tr('contact_prefix')} ${prop.ownerName}'),
        content: Text(
          '${s.tr('flat_number')}: ${prop.flatNumber} (${prop.wing})\n${s.tr('phone')}: ${prop.contactPhone}\n\n${s.tr('inquiry_note')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.tr('close')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      '${s.tr('inquiry_sent')} ${prop.ownerName} (${prop.contactPhone})'),
                ),
              );
            },
            child: Text(s.tr('request_callback')),
          ),
        ],
      ),
    );
  }

  void _showAddPropertyModal(BuildContext context, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final state = StateScope.read(context);
    final flatCtrl =
        TextEditingController(text: state.currentUser?.flatNumber ?? '');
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
                  Text(
                    s.tr('post_flat_title'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ListingType>(
                    segments: [
                      ButtonSegment(
                          value: ListingType.rent,
                          label: Text(s.listingTypeLabel(ListingType.rent))),
                      ButtonSegment(
                          value: ListingType.sale,
                          label: Text(s.listingTypeLabel(ListingType.sale))),
                    ],
                    selected: {type},
                    onSelectionChanged: (set) => setSheet(() => type = set.first),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: flatCtrl,
                          validator: (v) =>
                              Validators.requiredField(v, s.tr('flat_number'), s),
                          decoration:
                              InputDecoration(labelText: s.tr('flat_number')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: wing,
                          decoration: InputDecoration(labelText: s.tr('wing')),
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
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('headline'), s),
                    decoration: InputDecoration(
                      labelText: s.tr('headline'),
                      hintText: 'e.g. Spacious 2 BHK with Balcony',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: bhk,
                          decoration: InputDecoration(labelText: s.tr('config')),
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
                          validator: (v) =>
                              Validators.positiveNumber(v, s.tr('area_sqft'), s),
                          decoration:
                              InputDecoration(labelText: s.tr('area_sqft')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: priceCtrl,
                    validator: (v) => Validators.requiredField(
                        v,
                        type == ListingType.sale
                            ? s.tr('expected_price')
                            : s.tr('monthly_rent'),
                        s),
                    decoration: InputDecoration(
                      labelText: type == ListingType.sale
                          ? s.tr('expected_price')
                          : s.tr('monthly_rent'),
                      hintText: type == ListingType.sale
                          ? 'e.g. Rs. 1.15 Cr'
                          : 'e.g. Rs. 36,000 / month',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: furnishing,
                    decoration: InputDecoration(labelText: s.tr('furnishing')),
                    items: const [
                      'Unfurnished',
                      'Semi-Furnished',
                      'Fully Furnished',
                    ]
                        .map((f) => DropdownMenuItem(
                            value: f, child: Text(s.term(f))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => furnishing = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('flat_highlights'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('flat_highlights')),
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
                                ? s.tr('listing_published')
                                : s.tr('listing_submitted'),
                          ),
                        ),
                      );
                    },
                    child: Text(s.tr('submit_listing')),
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
