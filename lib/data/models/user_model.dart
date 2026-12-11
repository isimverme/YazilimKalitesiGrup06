/// `users` tablosunu temsil eden veri modeli.
class UserModel {
  const UserModel({
    this.id,
    required this.username,
    required this.passwordHash,
    required this.role,
    this.isActive = true,
  });

  static const String roleAdmin = 'admin';
  static const String roleStaff = 'staff';

  final int? id;
  final String username;
  final String passwordHash;
  final String role;
  final bool isActive;

  bool get isAdmin => role == roleAdmin;

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      username: map['username'] as String,
      passwordHash: map['password_hash'] as String,
      role: map['role'] as String,
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'username': username,
      'password_hash': passwordHash,
      'role': role,
      'is_active': isActive ? 1 : 0,
    };
  }

  UserModel copyWith({
    int? id,
    String? username,
    String? passwordHash,
    String? role,
    bool? isActive,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.id == id &&
        other.username == username &&
        other.passwordHash == passwordHash &&
        other.role == role &&
        other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(id, username, passwordHash, role, isActive);

  @override
  String toString() =>
      'UserModel(id: $id, username: $username, role: $role, isActive: $isActive)';
}
