import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/parking_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class ParkingScreen extends StatefulWidget {
  final bool allowManagement;
  const ParkingScreen({super.key, this.allowManagement = false});

  @override
  State<ParkingScreen> createState() => _ParkingScreenState();
}

class _ParkingScreenState extends State<ParkingScreen> {
  ParkingStatus? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;
    final userFlat = state.currentUser?.flatNumber ?? 'A-402';

    final mySlots =
        state.parkingSlots.where((slot) => slot.allocatedFlat == userFlat).toList();

    final filtered = state.parkingSlots.where((slot) {
      if (_filterStatus == null) return true;
      return slot.status == _filterStatus;
    }).toList();

    final vacantCount =
        state.parkingSlots.where((slot) => slot.status == ParkingStatus.vacant).length;
    final visitorCount =
        state.parkingSlots.where((slot) => slot.status == ParkingStatus.visitor).length;

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('parking_information'))),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAddSlotModal(context, s),
              icon: const Icon(Icons.add_rounded),
              label: Text(s.tr('add_slot')),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: s.tr('total_slots'),
                  value: '${state.parkingSlots.length}',
                  icon: Icons.local_parking_rounded,
                  accentColor: AppTheme.accentColor(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  title: s.tr('vacant'),
                  value: '$vacantCount',
                  icon: Icons.check_circle_outline,
                  accentColor: AppTheme.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  title: s.tr('visitor_bays'),
                  value: '$visitorCount',
                  icon: Icons.directions_car_outlined,
                  accentColor: AppTheme.skySecondary,
                ),
              ),
            ],
          ),
          if (!canManage && mySlots.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionHeader(title: '${s.tr('my_allotted_slots')} ($userFlat)'),
            const SizedBox(height: 8),
            ...mySlots.map((slot) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    borderColor: AppTheme.skySecondary,
                    color: AppTheme.softSkyColor(context).withValues(alpha: 0.45),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.navyPrimary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            slot.vehicleType == VehicleType.twoWheeler
                                ? Icons.two_wheeler_rounded
                                : slot.vehicleType == VehicleType.ev
                                    ? Icons.electric_car_rounded
                                    : Icons.directions_car_rounded,
                            color: AppTheme.skyLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${slot.slotCode} • ${s.term(slot.level)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.headingColor(context),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${slot.vehicleModel ?? ''} (${slot.vehicleNumber ?? ''})',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondaryColor(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: s.vehicleTypeLabel(slot.vehicleType),
                          textColor: AppTheme.headingColor(context),
                          bgColor: AppTheme.cardColor(context),
                        ),
                      ],
                    ),
                  ),
                )),
          ],
          const SizedBox(height: 14),
          SectionHeader(title: s.tr('all_parking_bays')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(s.tr('all')),
                selected: _filterStatus == null,
                onSelected: (_) => setState(() => _filterStatus = null),
              ),
              ...ParkingStatus.values.map(
                (st) => ChoiceChip(
                  label: Text(s.parkingStatusLabel(st)),
                  selected: _filterStatus == st,
                  onSelected: (_) => setState(() => _filterStatus = st),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...filtered.map(
            (slot) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap:
                    canManage ? () => _showAllocateModal(context, slot, s) : null,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.softSkyColor(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        slot.vehicleType == VehicleType.twoWheeler
                            ? Icons.two_wheeler_rounded
                            : slot.vehicleType == VehicleType.ev
                                ? Icons.ev_station_rounded
                                : Icons.directions_car_filled_rounded,
                        color: AppTheme.accentColor(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${slot.slotCode} (${s.vehicleTypeLabel(slot.vehicleType)})',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.headingColor(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            slot.status == ParkingStatus.occupied
                                ? '${slot.allocatedFlat} • ${slot.ownerName} • ${slot.vehicleNumber ?? ''}'
                                : '${s.term(slot.level)} • ${s.tr('available_for')} ${slot.status == ParkingStatus.visitor ? s.tr('visitors') : s.tr('allocation')}',
                            style: TextStyle(
                              fontSize: 12.5,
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
                        StatusBadge(
                          label: s.parkingStatusLabel(slot.status),
                          textColor: _statusColor(context, slot.status),
                          bgColor: _statusBg(context, slot.status),
                        ),
                        if (canManage) ...[
                          const SizedBox(height: 4),
                          Text(
                            s.tr('tap_to_manage'),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.skySecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(BuildContext context, ParkingStatus st) {
    switch (st) {
      case ParkingStatus.occupied:
        return AppTheme.headingColor(context);
      case ParkingStatus.vacant:
        return AppTheme.success;
      case ParkingStatus.visitor:
        return AppTheme.skySecondary;
    }
  }

  Color _statusBg(BuildContext context, ParkingStatus st) {
    switch (st) {
      case ParkingStatus.occupied:
        return AppTheme.borderColor(context);
      case ParkingStatus.vacant:
        return AppTheme.softSuccessColor(context);
      case ParkingStatus.visitor:
        return AppTheme.softSkyColor(context);
    }
  }

  void _showAllocateModal(
      BuildContext context, ParkingSlotModel slot, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final flatCtrl = TextEditingController(text: slot.allocatedFlat ?? '');
    final ownerCtrl = TextEditingController(text: slot.ownerName ?? '');
    final numCtrl = TextEditingController(text: slot.vehicleNumber ?? '');
    final modelCtrl = TextEditingController(text: slot.vehicleModel ?? '');
    ParkingStatus status = slot.status;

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
                    '${s.tr('manage_slot')} ${slot.slotCode}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ParkingStatus>(
                    initialValue: status,
                    decoration: InputDecoration(labelText: s.tr('slot_status')),
                    items: ParkingStatus.values
                        .map((st) => DropdownMenuItem(
                            value: st, child: Text(s.parkingStatusLabel(st))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => status = v);
                    },
                  ),
                  if (status == ParkingStatus.occupied) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: flatCtrl,
                      validator: (v) =>
                          Validators.requiredField(v, s.tr('flat_number'), s),
                      decoration:
                          InputDecoration(labelText: s.tr('flat_number')),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: ownerCtrl,
                      validator: (v) =>
                          Validators.requiredField(v, s.tr('resident_name'), s),
                      decoration:
                          InputDecoration(labelText: s.tr('resident_name')),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: numCtrl,
                      validator: (v) =>
                          Validators.requiredField(v, s.tr('vehicle_number'), s),
                      decoration:
                          InputDecoration(labelText: s.tr('vehicle_number')),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: modelCtrl,
                      decoration:
                          InputDecoration(labelText: s.tr('vehicle_model')),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (status == ParkingStatus.occupied &&
                          !(formKey.currentState?.validate() ?? false)) {
                        return;
                      }
                      StateScope.read(context).allocateParkingSlot(
                        slotId: slot.id,
                        status: status,
                        flatNumber: flatCtrl.text,
                        ownerName: ownerCtrl.text,
                        vehicleNumber: numCtrl.text,
                        vehicleModel: modelCtrl.text,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text('${s.tr('slot_updated')} ${slot.slotCode}')),
                      );
                    },
                    child: Text(s.tr('update_allocation')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddSlotModal(BuildContext context, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final levelCtrl = TextEditingController(text: 'Basement P2');
    VehicleType vType = VehicleType.fourWheeler;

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
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.tr('add_parking_slot'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(ctx),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: codeCtrl,
                  validator: (v) =>
                      Validators.requiredField(v, s.tr('slot_code'), s),
                  decoration: InputDecoration(
                    labelText: s.tr('slot_code'),
                    hintText: 'e.g. P2-209',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: levelCtrl,
                  validator: (v) =>
                      Validators.requiredField(v, s.tr('zone_level'), s),
                  decoration: InputDecoration(labelText: s.tr('zone_level')),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<VehicleType>(
                  initialValue: vType,
                  decoration: InputDecoration(labelText: s.tr('vehicle_type')),
                  items: VehicleType.values
                      .map((t) => DropdownMenuItem(
                          value: t, child: Text(s.vehicleTypeLabel(t))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => vType = v);
                  },
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    StateScope.read(context).addParkingSlot(
                      slotCode: codeCtrl.text,
                      level: levelCtrl.text,
                      vehicleType: vType,
                    );
                    Navigator.pop(ctx);
                  },
                  child: Text(s.tr('create_parking_slot')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
