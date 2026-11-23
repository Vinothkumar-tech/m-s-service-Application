class TechnicianModel {
  final String id;
  final String name;
  final String mobile;
  final String email;
  final String role;
  final List<String> specialties;
  final String status; // 'Active', 'Inactive'
  final int assignedServices;
  final int completedServices;
  final String address;
  final String qualification;
  final String experience;
  final DateTime joinDate;
  final double rating;
  final double monthlyEarnings;

  const TechnicianModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.email,
    required this.role,
    required this.specialties,
    required this.status,
    required this.assignedServices,
    required this.completedServices,
    required this.address,
    required this.qualification,
    required this.experience,
    required this.joinDate,
    this.rating = 4.8,
    this.monthlyEarnings = 28500.0,
  });

  TechnicianModel copyWith({
    String? id,
    String? name,
    String? mobile,
    String? email,
    String? role,
    List<String>? specialties,
    String? status,
    int? assignedServices,
    int? completedServices,
    String? address,
    String? qualification,
    String? experience,
    DateTime? joinDate,
    double? rating,
    double? monthlyEarnings,
  }) {
    return TechnicianModel(
      id: id ?? this.id,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      role: role ?? this.role,
      specialties: specialties ?? this.specialties,
      status: status ?? this.status,
      assignedServices: assignedServices ?? this.assignedServices,
      completedServices: completedServices ?? this.completedServices,
      address: address ?? this.address,
      qualification: qualification ?? this.qualification,
      experience: experience ?? this.experience,
      joinDate: joinDate ?? this.joinDate,
      rating: rating ?? this.rating,
      monthlyEarnings: monthlyEarnings ?? this.monthlyEarnings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mobile': mobile,
      'email': email,
      'role': role,
      'specialties': specialties,
      'status': status,
      'assignedServices': assignedServices,
      'completedServices': completedServices,
      'address': address,
      'qualification': qualification,
      'experience': experience,
      'joinDate': joinDate.toIso8601String().split('T').first,
      'rating': rating,
      'monthlyEarnings': monthlyEarnings,
    };
  }

  factory TechnicianModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedJoinDate;
    try {
      parsedJoinDate = DateTime.parse(json['joinDate']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedJoinDate = DateTime.now();
    }

    List<String> specs = [];
    if (json['specialties'] is List) {
      specs = (json['specialties'] as List).map((e) => e.toString()).toList();
    }

    return TechnicianModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Service Specialist',
      specialties: specs.isNotEmpty ? specs : ['General Appliance Service'],
      status: json['status']?.toString() ?? 'Active',
      assignedServices: (json['assignedServices'] as num?)?.toInt() ?? 0,
      completedServices: (json['completedServices'] as num?)?.toInt() ?? 0,
      address: json['address']?.toString() ?? '#12, Main Road',
      qualification: json['qualification']?.toString() ?? 'Diploma / ITI',
      experience: json['experience']?.toString() ?? '3 Years',
      joinDate: parsedJoinDate,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      monthlyEarnings: (json['monthlyEarnings'] as num?)?.toDouble() ?? 28500.0,
    );
  }
}
