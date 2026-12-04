import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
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
    final canManage = widget.allowManagement || state.isCommittee;
    final userFlat = state.currentUser?.flatNumber ?? 'A-402';

    final mySlots =
        state.parkingSlots.where((s) => s.allocatedFlat == userFlat).toList();

    final filtered = state.parkingSlots.where((s) {
      if (_filterStatus == null) return true;
      return s.status == _filterStatus;
    }).toList();

    final vacantCount =
        state.parkingSlots.where((s) => s.status == ParkingStatus.vacant).length;
    final visitorCount =
        state.parkingSlots.where((s) => s.status == ParkingStatus.visitor).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Parking Information')),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAddSlotModal(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Slot'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Total Slots',
                  value: '${state.parkingSlots.length}',
                  icon: Icons.local_parking_rounded,
                  accentColor: AppTheme.navyPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  title: 'Vacant',
                  value: '$vacantCount',
                  icon: Icons.check_circle_outline,
                  accentColor: AppTheme.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  title: 'Visitor Bays',
                  value: '$visitorCount',
                  icon: Icons.directions_car_outlined,
                  accentColor: AppTheme.skySecondary,
                ),
              ),
            ],
          ),
          if (!canManage && mySlots.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionHeader(title: 'My Allotted Slots ($userFlat)'),
            const SizedBox(height: 8),
            ...mySlots.map((slot) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    borderColor: AppTheme.skySecondary,
                    color: AppTheme.skySoft.withValues(alpha: 0.35),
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
                                '${slot.slotCode} • ${slot.level}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navyPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${slot.vehicleModel ?? ''} (${slot.vehicleNumber ?? ''})',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: slot.vehicleType.label,
                          textColor: AppTheme.navyPrimary,
                          bgColor: Colors.white,
                        ),
                      ],
                    ),
                  ),
                )),
          ],
          const SizedBox(height: 14),
          const SectionHeader(title: 'All Society Parking Bays'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filterStatus == null,
                onSelected: (_) => setState(() => _filterStatus = null),
              ),
              ...ParkingStatus.values.map(
                (st) => ChoiceChip(
                  label: Text(st.label),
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
                onTap: canManage ? () => _showAllocateModal(context, slot) : null,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.skySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        slot.vehicleType == VehicleType.twoWheeler
                            ? Icons.two_wheeler_rounded
                            : slot.vehicleType == VehicleType.ev
                                ? Icons.ev_station_rounded
                                : Icons.directions_car_filled_rounded,
                        color: AppTheme.navyPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${slot.slotCode} (${slot.vehicleType.label})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            slot.status == ParkingStatus.occupied
                                ? '${slot.allocatedFlat} • ${slot.ownerName} • ${slot.vehicleNumber ?? ''}'
                                : '${slot.level} • Available for ${slot.status == ParkingStatus.visitor ? 'Visitors' : 'Allocation'}',
                            style: const TextStyle(
                              fontSize: 12.5,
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
                        StatusBadge(
                          label: slot.status.label,
                          textColor: _statusColor(slot.status),
                          bgColor: _statusBg(slot.status),
                        ),
                        if (canManage) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Tap to Manage',
                            style: TextStyle(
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

  Color _statusColor(ParkingStatus s) {
    switch (s) {
      case ParkingStatus.occupied:
        return AppTheme.navyPrimary;
      case ParkingStatus.vacant:
        return AppTheme.success;
      case ParkingStatus.visitor:
        return AppTheme.skySecondary;
    }
  }

  Color _statusBg(ParkingStatus s) {
    switch (s) {
      case ParkingStatus.occupied:
        return AppTheme.borderLight;
      case ParkingStatus.vacant:
        return AppTheme.successSoft;
      case ParkingStatus.visitor:
        return AppTheme.skySoft;
    }
  }

  void _showAllocateModal(BuildContext context, ParkingSlotModel slot) {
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
                    'Manage Slot ${slot.slotCode}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ParkingStatus>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Slot Status'),
                    items: ParkingStatus.values
                        .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => status = v);
                    },
                  ),
                  if (status == ParkingStatus.occupied) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: flatCtrl,
                      validator: (v) => Validators.requiredField(v, 'Flat No'),
                      decoration: const InputDecoration(labelText: 'Flat Number'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: ownerCtrl,
                      validator: (v) => Validators.requiredField(v, 'Owner Name'),
                      decoration: const InputDecoration(labelText: 'Resident Name'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: numCtrl,
                      validator: (v) => Validators.requiredField(v, 'Vehicle No'),
                      decoration: const InputDecoration(labelText: 'Vehicle Number'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: modelCtrl,
                      decoration: const InputDecoration(labelText: 'Vehicle Model'),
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
                        SnackBar(content: Text('Updated slot ${slot.slotCode}')),
                      );
                    },
                    child: const Text('Update Allocation'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddSlotModal(BuildContext context) {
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
                const Text(
                  'Add New Parking Slot',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navyPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: codeCtrl,
                  validator: (v) => Validators.requiredField(v, 'Slot Code'),
                  decoration: const InputDecoration(
                    labelText: 'Slot Code',
                    hintText: 'e.g. P2-209',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: levelCtrl,
                  validator: (v) => Validators.requiredField(v, 'Zone/Level'),
                  decoration: const InputDecoration(labelText: 'Zone / Level'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<VehicleType>(
                  initialValue: vType,
                  decoration: const InputDecoration(labelText: 'Vehicle Type'),
                  items: VehicleType.values
                      .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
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
                  child: const Text('Create Parking Slot'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
