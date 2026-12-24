class User {
  final String id;
  final String email;
  final String name;
  final String? avatar;
  final DateTime createdAt;
  final bool isLoggedIn;
  final String themeMode; // 'light', 'dark', 'night_stars'
  final String language; // 'vi', 'en'

  User({
    required this.id,
    required this.email,
    required this.name,
    this.avatar,
    required this.createdAt,
    this.isLoggedIn = false,
    this.themeMode = 'light',
    this.language = 'vi',
  });

  User copyWith({
    String? id,
    String? email,
    String? name,
    String? avatar,
    DateTime? createdAt,
    bool? isLoggedIn,
    String? themeMode,
    String? language,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
    );
  }
}
