import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String email;
  final String name;
  final String? phoneNumber;
  final String role;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    this.phoneNumber,
    this.role = 'customer',
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  AppUser copyWith({
    String? uid,
    String? email,
    String? name,
    String? phoneNumber,
    String? role,
    DateTime? createdAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'fullName': name,
      'phoneNumber': phoneNumber ?? '',
      'phone': phoneNumber ?? '',
      'role': role,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory AppUser.fromMap(
    Map<String, dynamic> map, {
    String? uid,
    String? email,
    bool? isAdmin,
  }) {
    DateTime? parsedCreatedAt;
    final rawCreatedAt = map['createdAt'];
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    }

    final effectiveRole = (isAdmin == true) ? 'admin' : 'customer';

    return AppUser(
      uid: uid ?? map['uid'] as String? ?? '',
      email: email ?? map['email'] as String? ?? '',
      name: map['name'] as String? ?? map['fullName'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? map['phone'] as String?,
      role: effectiveRole,
      createdAt: parsedCreatedAt,
    );
  }
}
