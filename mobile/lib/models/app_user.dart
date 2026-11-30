class AppUser {
  final String id;
  final String shopId;
  final String username;
  final String fullName;
  final String role;

  const AppUser({
    required this.id,
    required this.shopId,
    required this.username,
    required this.fullName,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        shopId: json['shopId'] as String,
        username: json['username'] as String,
        fullName: json['fullName'] as String,
        role: json['role'] as String,
      );

  bool get isAdmin => role == 'ADMIN';
}
