import '../../core/constants/app_constants.dart';

class AccountTransactionModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final double amount;
  final TransactionType type;
  final DateTime date;
  final String? referenceNo;

  const AccountTransactionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
    this.referenceNo,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'amount': amount,
        'type': type.name,
        'date': date.toIso8601String(),
        'referenceNo': referenceNo,
      };
}

class MaintenanceDueModel {
  final String id;
  final String flatNumber;
  final String residentName;
  final String billingMonth;
  final double amount;
  final DateTime dueDate;
  final bool isPaid;
  final DateTime? paidOn;
  final String? receiptNo;

  const MaintenanceDueModel({
    required this.id,
    required this.flatNumber,
    required this.residentName,
    required this.billingMonth,
    required this.amount,
    required this.dueDate,
    required this.isPaid,
    this.paidOn,
    this.receiptNo,
  });

  MaintenanceDueModel copyWith({
    bool? isPaid,
    DateTime? paidOn,
    String? receiptNo,
  }) {
    return MaintenanceDueModel(
      id: id,
      flatNumber: flatNumber,
      residentName: residentName,
      billingMonth: billingMonth,
      amount: amount,
      dueDate: dueDate,
      isPaid: isPaid ?? this.isPaid,
      paidOn: paidOn ?? this.paidOn,
      receiptNo: receiptNo ?? this.receiptNo,
    );
  }
}
