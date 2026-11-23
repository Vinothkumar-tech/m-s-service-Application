class AdminUserModel {
  final String id;
  final String name;
  final String email;
  final String mobile;
  final String role;
  final String avatarUrl;
  final DateTime lastLogin;

  const AdminUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.role,
    this.avatarUrl = '',
    required this.lastLogin,
  });

  AdminUserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? mobile,
    String? role,
    String? avatarUrl,
    DateTime? lastLogin,
  }) {
    return AdminUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    return AdminUserModel(
      id: json['id']?.toString() ?? json['admin_id']?.toString() ?? 'ADM-001',
      name: json['name']?.toString() ?? json['admin_name']?.toString() ?? 'M. S. Vijayaraghavan',
      email: json['email']?.toString() ?? 'admin@msservice.in',
      mobile: json['mobile']?.toString() ?? json['mobile_number']?.toString() ?? '9845012345',
      role: json['role']?.toString() ?? 'Managing Director & Owner',
      avatarUrl: json['avatarUrl']?.toString() ?? '',
      lastLogin: json['lastLogin'] != null
          ? DateTime.tryParse(json['lastLogin'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'mobile': mobile,
      'role': role,
      'avatarUrl': avatarUrl,
      'lastLogin': lastLogin.toIso8601String(),
    };
  }
}
