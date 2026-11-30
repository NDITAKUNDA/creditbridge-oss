class User {
  final int id;
  final int roleId;
  final String firstName;
  final String lastName;
  final String userName;
  final String? email;
  final String phone;
  final DateTime? dateOfBirth;
  final String? province;
  final String? district;
  final int occupationCategory;
  final int primaryMobilePlatform;
  final int yearsUsing;
  final DateTime? lastLogin;
  final bool isActive;
  final bool isLocked;
  final bool biometricEnabled;
  final String? profileImagePath;
  final String? idDocumentPath;
  final int kycStatus; // 0=Unverified, 1=Pending, 2=Verified, 3=Rejected
  final DateTime createdDate;
  final DateTime updatedAt;

  User({
    required this.id,
    required this.roleId,
    required this.firstName,
    required this.lastName,
    required this.userName,
    this.email,
    required this.phone,
    this.dateOfBirth,
    this.province,
    this.district,
    this.occupationCategory = 0,
    this.primaryMobilePlatform = 0,
    this.yearsUsing = 0,
    this.lastLogin,
    this.isActive = true,
    this.isLocked = false,
    this.biometricEnabled = false,
    this.profileImagePath,
    this.idDocumentPath,
    this.kycStatus = 0,
    required this.createdDate,
    required this.updatedAt,
  });

  String get fullName => '$firstName $lastName';

  String get kycLabel => switch (kycStatus) {
        1 => 'Pending',
        2 => 'Verified',
        3 => 'Rejected',
        _ => 'Unverified',
      };

  bool get isKycVerified => kycStatus == 2;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['Id'] ?? json['id'],
      roleId: json['RoleId'] ?? json['roleId'] ?? 0,
      firstName: json['FirstName'] ?? json['firstName'] ?? '',
      lastName: json['LastName'] ?? json['lastName'] ?? '',
      userName: json['UserName'] ?? json['userName'] ?? '',
      email: json['Email'] ?? json['email'],
      phone: json['Phone'] ?? json['phone'] ?? '',
      dateOfBirth: json['DateofBirth'] != null
          ? DateTime.tryParse(json['DateofBirth'])
          : json['dateOfBirth'] != null
              ? DateTime.tryParse(json['dateOfBirth'])
              : null,
      province: json['Province'] ?? json['province'],
      district: json['District'] ?? json['district'],
      occupationCategory:
          json['OccupationCategory'] ?? json['occupationCategory'] ?? 0,
      primaryMobilePlatform:
          json['PrimaryMobilePlatform'] ?? json['primaryMobilePlatform'] ?? 0,
      yearsUsing: json['YearsUsing'] ?? json['yearsUsing'] ?? 0,
      lastLogin: json['LastLogin'] != null
          ? DateTime.tryParse(json['LastLogin'])
          : null,
      isActive: json['IsActive'] ?? json['isActive'] ?? true,
      isLocked: json['IsLocked'] ?? json['isLocked'] ?? false,
      biometricEnabled:
          json['BiometricEnabled'] ?? json['biometricEnabled'] ?? false,
      profileImagePath: json['ProfileImagePath'] ?? json['profileImagePath'],
      idDocumentPath: json['IdDocumentPath'] ?? json['idDocumentPath'],
      kycStatus: json['KycStatus'] ?? json['kycStatus'] ?? 0,
      createdDate: DateTime.parse(json['CreatedDate'] ??
          json['createdDate'] ??
          DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['UpdatedAt'] ??
          json['updatedAt'] ??
          DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'RoleId': roleId,
      'FirstName': firstName,
      'LastName': lastName,
      'UserName': userName,
      'Email': email,
      'Phone': phone,
      'DateofBirth': dateOfBirth?.toIso8601String(),
      'Province': province,
      'District': district,
      'OccupationCategory': occupationCategory,
      'PrimaryMobilePlatform': primaryMobilePlatform,
      'YearsUsing': yearsUsing,
      'IsActive': isActive,
      'IsLocked': isLocked,
    };
  }
}
