class WorkerAttendanceLog {
  final String timestampLabel;
  final String gate;
  final bool isEntry;

  const WorkerAttendanceLog({
    required this.timestampLabel,
    required this.gate,
    required this.isEntry,
  });
}

class DomesticWorkerModel {
  final String id;
  final String name;
  final String serviceType; // Maid, Cook, Driver, Nanny, Car Cleaner
  final String phone;
  final List<String> assignedFlats;
  final String passId;
  final String shiftTiming;
  final bool isVerified;
  final bool isInsidePremises;
  final String idProofType;
  final List<WorkerAttendanceLog> logs;

  const DomesticWorkerModel({
    required this.id,
    required this.name,
    required this.serviceType,
    required this.phone,
    required this.assignedFlats,
    required this.passId,
    required this.shiftTiming,
    this.isVerified = false,
    this.isInsidePremises = false,
    this.idProofType = 'Aadhaar Verified',
    this.logs = const [],
  });

  DomesticWorkerModel copyWith({
    bool? isVerified,
    bool? isInsidePremises,
    List<String>? assignedFlats,
    List<WorkerAttendanceLog>? logs,
  }) {
    return DomesticWorkerModel(
      id: id,
      name: name,
      serviceType: serviceType,
      phone: phone,
      assignedFlats: assignedFlats ?? this.assignedFlats,
      passId: passId,
      shiftTiming: shiftTiming,
      isVerified: isVerified ?? this.isVerified,
      isInsidePremises: isInsidePremises ?? this.isInsidePremises,
      idProofType: idProofType,
      logs: logs ?? this.logs,
    );
  }
}
