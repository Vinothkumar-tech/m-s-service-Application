class TechnicianSalaryModel {
  final String id;
  final String month;
  final double basicSalary;
  final int totalWorkingDays;
  final int presentDays;
  final int leaveDays;
  final double foodAllowance;
  final double petrolAllowance;
  final double outsideWorkAllowance;
  final double overtimeAmount;
  final double performanceBonus;
  final double lossPay;
  final double insurance;
  final double esiPf;
  final String paymentStatus;
  final String? disbursedDate;

  const TechnicianSalaryModel({
    required this.id,
    required this.month,
    required this.basicSalary,
    required this.totalWorkingDays,
    required this.presentDays,
    required this.leaveDays,
    required this.foodAllowance,
    required this.petrolAllowance,
    required this.outsideWorkAllowance,
    required this.overtimeAmount,
    required this.performanceBonus,
    required this.lossPay,
    required this.insurance,
    required this.esiPf,
    required this.paymentStatus,
    this.disbursedDate,
  });

  double get totalEarnings =>
      basicSalary +
      foodAllowance +
      petrolAllowance +
      outsideWorkAllowance +
      overtimeAmount +
      performanceBonus;

  double get totalDeductions => lossPay + insurance + esiPf;

  double get netSalary => totalEarnings - totalDeductions;

  factory TechnicianSalaryModel.fromJson(Map<String, dynamic> json) {
    return TechnicianSalaryModel(
      id: json['id']?.toString() ?? '',
      month: json['month']?.toString() ?? '',
      basicSalary: (json['basicSalary'] as num?)?.toDouble() ?? 0.0,
      totalWorkingDays: (json['totalWorkingDays'] as num?)?.toInt() ?? 26,
      presentDays: (json['presentDays'] as num?)?.toInt() ?? 25,
      leaveDays: (json['leaveDays'] as num?)?.toInt() ?? 1,
      foodAllowance: (json['foodAllowance'] as num?)?.toDouble() ?? 0.0,
      petrolAllowance: (json['petrolAllowance'] as num?)?.toDouble() ?? 0.0,
      outsideWorkAllowance: (json['outsideWorkAllowance'] as num?)?.toDouble() ?? 0.0,
      overtimeAmount: (json['overtimeAmount'] as num?)?.toDouble() ?? 0.0,
      performanceBonus: (json['performanceBonus'] as num?)?.toDouble() ?? 0.0,
      lossPay: (json['lossPay'] as num?)?.toDouble() ?? 0.0,
      insurance: (json['insurance'] as num?)?.toDouble() ?? 0.0,
      esiPf: (json['esiPf'] as num?)?.toDouble() ?? 0.0,
      paymentStatus: json['paymentStatus']?.toString() ?? 'Pending',
      disbursedDate: json['disbursedDate']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'month': month,
      'basicSalary': basicSalary,
      'totalWorkingDays': totalWorkingDays,
      'presentDays': presentDays,
      'leaveDays': leaveDays,
      'foodAllowance': foodAllowance,
      'petrolAllowance': petrolAllowance,
      'outsideWorkAllowance': outsideWorkAllowance,
      'overtimeAmount': overtimeAmount,
      'performanceBonus': performanceBonus,
      'lossPay': lossPay,
      'insurance': insurance,
      'esiPf': esiPf,
      'paymentStatus': paymentStatus,
      'disbursedDate': disbursedDate,
    };
  }
}
