class UserProfile {
  final int id;
  final String fullName;
  final String email;
  final String bowlingArm; // 'Right-Arm' | 'Left-Arm'
  final String bowlingStyle; // 'Fast' | 'Medium' | 'Spin'

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.bowlingArm,
    required this.bowlingStyle,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] ?? 1,
      fullName: json['full_name'] ?? 'Muhammad Umair',
      email: json['email'] ?? 'umair@cricksense.ai',
      bowlingArm: json['bowling_arm'] ?? 'Right-Arm',
      bowlingStyle: json['bowling_style'] ?? 'Fast',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'email': email,
    'bowling_arm': bowlingArm,
    'bowling_style': bowlingStyle,
  };
}
