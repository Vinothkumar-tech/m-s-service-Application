class CustomerUserModel {
  final String id;
  final String name;
  final String email;
  final String mobile;
  final String defaultAddress;
  final List<String> savedAddresses;
  final DateTime memberSince;
  final String? avatarUrl;

  CustomerUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.defaultAddress,
    required this.savedAddresses,
    required this.memberSince,
    this.avatarUrl,
  });

  CustomerUserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? mobile,
    String? defaultAddress,
    List<String>? savedAddresses,
    DateTime? memberSince,
    String? avatarUrl,
  }) {
    return CustomerUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      defaultAddress: defaultAddress ?? this.defaultAddress,
      savedAddresses: savedAddresses ?? this.savedAddresses,
      memberSince: memberSince ?? this.memberSince,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}
