import '../../domain/entities/user.dart';

class UserModel extends User {
  UserModel({
    required String id,
    required String email,
    required String name,
    String? avatar,
    required DateTime createdAt,
    bool isLoggedIn = false,
    String themeMode = 'light',
    String language = 'vi',
  }) : super(
    id: id,
    email: email,
    name: name,
    avatar: avatar,
    createdAt: createdAt,
    isLoggedIn: isLoggedIn,
    themeMode: themeMode,
    language: language,
  );

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      avatar: json['avatar'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isLoggedIn: json['isLoggedIn'] as bool? ?? false,
      themeMode: json['themeMode'] as String? ?? 'light',
      language: json['language'] as String? ?? 'vi',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'avatar': avatar,
    'createdAt': createdAt.toIso8601String(),
    'isLoggedIn': isLoggedIn,
    'themeMode': themeMode,
    'language': language,
  };
}
