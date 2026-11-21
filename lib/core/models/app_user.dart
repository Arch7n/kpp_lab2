/// User model representing the profile stored in Firebase Auth & Firestore
class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.phone,
    this.language = 'Українська',
    this.hasPassword = false,
    this.hasGoogle = false,
    this.statusNotifications = true,
    this.storageReminders = true,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final String? phone;
  final String language;

  /// Whether the account has email/password provider linked
  final bool hasPassword;

  /// Whether Google sign-in is linked
  final bool hasGoogle;

  final bool statusNotifications;
  final bool storageReminders;

  String get titleName {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return email ?? 'Користувач';
  }

  String get initial {
    final t = titleName;
    if (t.isEmpty) return '?';
    return String.fromCharCode(t.runes.first).toUpperCase();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'phone': phone,
      'language': language,
      'statusNotifications': statusNotifications,
      'storageReminders': storageReminders,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  factory AppUser.fromFirestore(Map<String, dynamic> data, String uid) {
    return AppUser(
      uid: uid,
      email: data['email'] as String?,
      displayName: data['displayName'] as String?,
      photoUrl: data['photoUrl'] as String?,
      phone: data['phone'] as String?,
      language: data['language'] as String? ?? 'Українська',
      statusNotifications: data['statusNotifications'] as bool? ?? true,
      storageReminders: data['storageReminders'] as bool? ?? true,
    );
  }

  AppUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    String? phone,
    String? language,
    bool? hasPassword,
    bool? hasGoogle,
    bool? statusNotifications,
    bool? storageReminders,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      phone: phone ?? this.phone,
      language: language ?? this.language,
      hasPassword: hasPassword ?? this.hasPassword,
      hasGoogle: hasGoogle ?? this.hasGoogle,
      statusNotifications: statusNotifications ?? this.statusNotifications,
      storageReminders: storageReminders ?? this.storageReminders,
    );
  }
}
