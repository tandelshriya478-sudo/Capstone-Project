import '../../core/constants/app_constants.dart';

class ParkingSlotModel {
  final String id;
  final String slotCode;
  final String level;
  final VehicleType vehicleType;
  final ParkingStatus status;
  final String? allocatedFlat;
  final String? ownerName;
  final String? vehicleNumber;
  final String? vehicleModel;

  const ParkingSlotModel({
    required this.id,
    required this.slotCode,
    required this.level,
    required this.vehicleType,
    required this.status,
    this.allocatedFlat,
    this.ownerName,
    this.vehicleNumber,
    this.vehicleModel,
  });

  ParkingSlotModel copyWith({
    VehicleType? vehicleType,
    ParkingStatus? status,
    String? allocatedFlat,
    String? ownerName,
    String? vehicleNumber,
    String? vehicleModel,
    bool clearAllocation = false,
  }) {
    return ParkingSlotModel(
      id: id,
      slotCode: slotCode,
      level: level,
      vehicleType: vehicleType ?? this.vehicleType,
      status: status ?? this.status,
      allocatedFlat: clearAllocation ? null : (allocatedFlat ?? this.allocatedFlat),
      ownerName: clearAllocation ? null : (ownerName ?? this.ownerName),
      vehicleNumber: clearAllocation ? null : (vehicleNumber ?? this.vehicleNumber),
      vehicleModel: clearAllocation ? null : (vehicleModel ?? this.vehicleModel),
    );
  }
}
