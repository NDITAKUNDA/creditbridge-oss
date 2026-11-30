class UserSession {
  final int id;
  final String fullName;
  final String userName;
  final String phone;
  final String permissions;
  final String token;

  UserSession({
    required this.id,
    required this.fullName,
    required this.userName,
    required this.phone,
    required this.permissions,
    required this.token,
  });

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['Id'] ?? json['id'],
      fullName: json['FullName'] ?? json['fullName'] ?? '',
      userName: json['UserName'] ?? json['userName'] ?? '',
      phone: json['Phone'] ?? json['phone'] ?? '',
      permissions: json['Permissions'] ?? json['permissions'] ?? '',
      token: json['Token'] ?? json['token'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'FullName': fullName,
      'UserName': userName,
      'Phone': phone,
      'Permissions': permissions,
      'Token': token,
    };
  }
}
