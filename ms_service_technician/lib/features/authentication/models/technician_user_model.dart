import '../../../app/constants/app_enums.dart';

class TechnicianUserModel {
  final String id;
  final String name;
  final String email;
  final String mobile;
  final String role;
  final String address;
  final String qualification;
  final int experienceYears;
  final double rating;
  final int completedJobs;
  final int activeJobs;
  final DutyStatus dutyStatus;
  final String joinedDate;
  final String avatarUrl;

  const TechnicianUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.role,
    required this.address,
    required this.qualification,
    required this.experienceYears,
    required this.rating,
    required this.completedJobs,
    required this.activeJobs,
    required this.dutyStatus,
    required this.joinedDate,
    required this.avatarUrl,
  });

  TechnicianUserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? mobile,
    String? role,
    String? address,
    String? qualification,
    int? experienceYears,
    double? rating,
    int? completedJobs,
    int? activeJobs,
    DutyStatus? dutyStatus,
    String? joinedDate,
    String? avatarUrl,
  }) {
    return TechnicianUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      role: role ?? this.role,
      address: address ?? this.address,
      qualification: qualification ?? this.qualification,
      experienceYears: experienceYears ?? this.experienceYears,
      rating: rating ?? this.rating,
      completedJobs: completedJobs ?? this.completedJobs,
      activeJobs: activeJobs ?? this.activeJobs,
      dutyStatus: dutyStatus ?? this.dutyStatus,
      joinedDate: joinedDate ?? this.joinedDate,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  factory TechnicianUserModel.fromJson(Map<String, dynamic> json) {
    DutyStatus parseDutyStatus(String? str) {
      if (str == null) return DutyStatus.onDuty;
      final lower = str.toLowerCase();
      if (lower.contains('break')) return DutyStatus.onBreak;
      if (lower.contains('off') || lower.contains('inactive')) return DutyStatus.offDuty;
      return DutyStatus.onDuty;
    }

    return TechnicianUserModel(
      id: json['id']?.toString() ?? 'TECH-101',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Senior HVAC & Appliance Specialist',
      address: json['address']?.toString() ?? '14, Anna Main Rd, KK Nagar, Chennai - 600078',
      qualification: json['qualification']?.toString() ?? 'Diploma in Refrigeration & Air Conditioning (RAC)',
      experienceYears: (json['experienceYears'] as num?)?.toInt() ?? 6,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.9,
      completedJobs: (json['completedJobs'] as num?)?.toInt() ?? 42,
      activeJobs: (json['activeJobs'] as num?)?.toInt() ?? 2,
      dutyStatus: parseDutyStatus(json['dutyStatus']?.toString()),
      joinedDate: json['joinedDate']?.toString() ?? '12 Jan 2021',
      avatarUrl: json['avatarUrl']?.toString() ??
          'https://images.unsplash.com/photo-1540569014015-19a7be504e3a?w=150',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'mobile': mobile,
      'role': role,
      'address': address,
      'qualification': qualification,
      'experienceYears': experienceYears,
      'rating': rating,
      'completedJobs': completedJobs,
      'activeJobs': activeJobs,
      'dutyStatus': dutyStatus.name,
      'joinedDate': joinedDate,
      'avatarUrl': avatarUrl,
    };
  }
}
