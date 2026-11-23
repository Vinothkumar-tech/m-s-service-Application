class AttendanceModel {
  final String id;
  final DateTime date;
  final String status;
  final String? checkIn;
  final String? checkOut;
  final String? location;
  final String? workHours;
  final String? notes;

  const AttendanceModel({
    required this.id,
    required this.date,
    required this.status,
    this.checkIn,
    this.checkOut,
    this.location,
    this.workHours,
    this.notes,
  });

  AttendanceModel copyWith({
    String? id,
    DateTime? date,
    String? status,
    String? checkIn,
    String? checkOut,
    String? location,
    String? workHours,
    String? notes,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      date: date ?? this.date,
      status: status ?? this.status,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      location: location ?? this.location,
      workHours: workHours ?? this.workHours,
      notes: notes ?? this.notes,
    );
  }

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return AttendanceModel(
      id: json['id']?.toString() ?? '',
      date: parseDate(json['date']),
      status: json['status']?.toString() ?? 'Present',
      checkIn: json['checkIn']?.toString(),
      checkOut: json['checkOut']?.toString(),
      location: json['location']?.toString() ?? 'Chennai Service Hub',
      workHours: json['workHours']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'status': status,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'location': location,
      'workHours': workHours,
      'notes': notes,
    };
  }
}
