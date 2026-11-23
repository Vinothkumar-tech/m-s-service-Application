class SalaryModel {
  final String id;
  final String technicianId;
  final String technicianName;
  final String month;
  final double basicSalary;
  final int workingDays;
  final int leaveDays;
  final double foodAllowance;
  final double petrolAllowance;
  final double lossPay;
  final double insurance;
  final double esiPf;
  final double outsideWorkAllowance;
  final double overtimeAmount;
  final String paymentStatus; // 'Paid', 'Pending'
  final DateTime? paidDate;

  const SalaryModel({
    required this.id,
    required this.technicianId,
    required this.technicianName,
    required this.month,
    required this.basicSalary,
    required this.workingDays,
    required this.leaveDays,
    required this.foodAllowance,
    required this.petrolAllowance,
    required this.lossPay,
    required this.insurance,
    required this.esiPf,
    required this.outsideWorkAllowance,
    required this.overtimeAmount,
    required this.paymentStatus,
    this.paidDate,
  });

  double get totalEarnings {
    return basicSalary +
        foodAllowance +
        petrolAllowance +
        outsideWorkAllowance +
        overtimeAmount;
  }

  double get totalDeduction {
    return lossPay + insurance + esiPf;
  }

  double get netSalary {
    final net = totalEarnings - totalDeduction;
    return net > 0 ? net : 0.0;
  }

  SalaryModel copyWith({
    String? id,
    String? technicianId,
    String? technicianName,
    String? month,
    double? basicSalary,
    int? workingDays,
    int? leaveDays,
    double? foodAllowance,
    double? petrolAllowance,
    double? lossPay,
    double? insurance,
    double? esiPf,
    double? outsideWorkAllowance,
    double? overtimeAmount,
    String? paymentStatus,
    DateTime? paidDate,
  }) {
    return SalaryModel(
      id: id ?? this.id,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      month: month ?? this.month,
      basicSalary: basicSalary ?? this.basicSalary,
      workingDays: workingDays ?? this.workingDays,
      leaveDays: leaveDays ?? this.leaveDays,
      foodAllowance: foodAllowance ?? this.foodAllowance,
      petrolAllowance: petrolAllowance ?? this.petrolAllowance,
      lossPay: lossPay ?? this.lossPay,
      insurance: insurance ?? this.insurance,
      esiPf: esiPf ?? this.esiPf,
      outsideWorkAllowance: outsideWorkAllowance ?? this.outsideWorkAllowance,
      overtimeAmount: overtimeAmount ?? this.overtimeAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paidDate: paidDate ?? this.paidDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'month': month,
      'basicSalary': basicSalary,
      'workingDays': workingDays,
      'leaveDays': leaveDays,
      'foodAllowance': foodAllowance,
      'petrolAllowance': petrolAllowance,
      'lossPay': lossPay,
      'insurance': insurance,
      'esiPf': esiPf,
      'outsideWorkAllowance': outsideWorkAllowance,
      'overtimeAmount': overtimeAmount,
      'paymentStatus': paymentStatus,
      'paidDate': paidDate?.toIso8601String().split('T').first,
    };
  }

  factory SalaryModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedPaidDate;
    if (json['paidDate'] != null) {
      try {
        parsedPaidDate = DateTime.parse(json['paidDate'].toString());
      } catch (_) {}
    }

    return SalaryModel(
      id: json['id']?.toString() ?? '',
      technicianId: json['technicianId']?.toString() ?? '',
      technicianName: json['technicianName']?.toString() ?? 'Technician',
      month: json['month']?.toString() ?? 'September 2026',
      basicSalary: (json['basicSalary'] as num?)?.toDouble() ?? 25000.0,
      workingDays: (json['workingDays'] as num?)?.toInt() ?? 26,
      leaveDays: (json['leaveDays'] as num?)?.toInt() ?? 1,
      foodAllowance: (json['foodAllowance'] as num?)?.toDouble() ?? 1000.0,
      petrolAllowance: (json['petrolAllowance'] as num?)?.toDouble() ?? 1000.0,
      lossPay: (json['lossPay'] as num?)?.toDouble() ?? 0.0,
      insurance: (json['insurance'] as num?)?.toDouble() ?? 500.0,
      esiPf: (json['esiPf'] as num?)?.toDouble() ?? 1200.0,
      outsideWorkAllowance: (json['outsideWorkAllowance'] as num?)?.toDouble() ?? 800.0,
      overtimeAmount: (json['overtimeAmount'] as num?)?.toDouble() ?? 1200.0,
      paymentStatus: json['paymentStatus']?.toString() ?? 'Pending',
      paidDate: parsedPaidDate,
    );
  }
}
