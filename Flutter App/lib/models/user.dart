import 'json_utils.dart';

class AppUser {
  AppUser({required this.id, required this.fullName, required this.email, this.createdAt});

  final int id;
  final String fullName;
  final String email;
  final DateTime? createdAt;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: asInt(json['id']),
        fullName: json['full_name'] as String,
        email: json['email'] as String,
        createdAt: asDateOrNull(json['created_at']),
      );
}
