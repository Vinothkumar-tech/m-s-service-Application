class AttendanceModel {
  final String id;
  final String technicianId;
  final String technicianName;
  final DateTime date;
  final String status; // 'Present', 'Leave', 'Week Off', 'Half Day', 'Late', 'Permission', 'Outside Work'
  final String? checkIn;
  final String? checkOut;
  final String notes;

  const AttendanceModel({
    required this.id,
    required this.technicianId,
    required this.technicianName,
    required this.date,
    required this.status,
    this.checkIn,
    this.checkOut,
    this.notes = '',
  });

  AttendanceModel copyWith({
    String? id,
    String? technicianId,
    String? technicianName,
    DateTime? date,
    String? status,
    String? checkIn,
    String? checkOut,
    String? notes,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      date: date ?? this.date,
      status: status ?? this.status,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      notes: notes ?? this.notes,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'date': date.toIso8601String().split('T').first,
      'status': status,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'notes': notes,
    };
  }

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['date']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return AttendanceModel(
      id: json['id']?.toString() ?? '',
      technicianId: json['technicianId']?.toString() ?? '',
      technicianName: json['technicianName']?.toString() ?? 'Technician',
      date: parsedDate,
      status: json['status']?.toString() ?? 'Present',
      checkIn: json['checkIn']?.toString(),
      checkOut: json['checkOut']?.toString(),
      notes: json['notes']?.toString() ?? '',
    );
  }
}

class MonthlyAttendanceSummary {
  final int totalDays;
  final int present;
  final int weekOff;
  final int leave;
  final int halfDay;
  final int late;
  final int permission;
  final int outsideWork;
  final int pendingComplaints;
  final int repeatComplaints;
  final int billPending;
  final int totalComplaints;
  final int completedComplaints;
  final int sparePartsRequired;
  final int workDone;

  const MonthlyAttendanceSummary({
    required this.totalDays,
    required this.present,
    required this.weekOff,
    required this.leave,
    required this.halfDay,
    required this.late,
    required this.permission,
    required this.outsideWork,
    required this.pendingComplaints,
    required this.repeatComplaints,
    required this.billPending,
    required this.totalComplaints,
    required this.completedComplaints,
    required this.sparePartsRequired,
    required this.workDone,
  });

  factory MonthlyAttendanceSummary.fromJson(Map<String, dynamic> json) {
    return MonthlyAttendanceSummary(
      totalDays: (json['totalDays'] as num?)?.toInt() ?? 30,
      present: (json['present'] as num?)?.toInt() ?? 24,
      weekOff: (json['weekOff'] as num?)?.toInt() ?? 4,
      leave: (json['leave'] as num?)?.toInt() ?? 1,
      halfDay: (json['halfDay'] as num?)?.toInt() ?? 1,
      late: (json['late'] as num?)?.toInt() ?? 1,
      permission: (json['permission'] as num?)?.toInt() ?? 0,
      outsideWork: (json['outsideWork'] as num?)?.toInt() ?? 2,
      pendingComplaints: (json['pendingComplaints'] as num?)?.toInt() ?? 3,
      repeatComplaints: (json['repeatComplaints'] as num?)?.toInt() ?? 0,
      billPending: (json['billPending'] as num?)?.toInt() ?? 2,
      totalComplaints: (json['totalComplaints'] as num?)?.toInt() ?? 45,
      completedComplaints: (json['completedComplaints'] as num?)?.toInt() ?? 42,
      sparePartsRequired: (json['sparePartsRequired'] as num?)?.toInt() ?? 3,
      workDone: (json['workDone'] as num?)?.toInt() ?? 42,
    );
  }
}
