class ProfileResponseModel {
  final int? status;
  final String? message;
  final ProfileData? data;

  const ProfileResponseModel({
    this.status,
    this.message,
    this.data,
  });

  factory ProfileResponseModel.fromJson(Map<String, dynamic> json) {
    return ProfileResponseModel(
      status: json['status'] as int?,
      message: json['message'] as String?,
      data: json['data'] != null
          ? ProfileData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        'data': data?.toJson(),
      };
}

class ProfileData {
  final String name;
  final String email;
  final String contact;
  final String? alternateNumber;
  final String? profileImage;

  const ProfileData({
    required this.name,
    required this.email,
    required this.contact,
    this.alternateNumber,
    this.profileImage,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    return ProfileData(
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      contact: json['contact'] as String? ?? '',
      alternateNumber: json['alternate_number'] as String?,
      profileImage: json['profile_image'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'contact': contact,
        'alternate_number': alternateNumber,
        'profile_image': profileImage,
      };
}
