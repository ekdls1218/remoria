class User {
  final String id;
  final String? email;
  final String nickname;
  final String? profileImage;
  final DateTime createdAt;

  User({
    required this.id,
    this.email,
    required this.nickname,
    this.profileImage,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      nickname: json['nickname'],
      profileImage: json['profile_image'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nickname': nickname,
      'profile_image': profileImage,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
