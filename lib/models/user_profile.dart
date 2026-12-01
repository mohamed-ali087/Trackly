class UserProfile {
  final String userId;
  final String username;
  final String email;
  final String firstName;
  final String secondName;
  final DateTime dob;
  final bool isWorking;
  final int dependentsCount;
  final String currencyCode;
  final DateTime createdAt;
  final String? phoneNumber;

  UserProfile({
    required this.userId,
    required this.username,
    required this.email,
    required this.firstName,
    required this.secondName,
    required this.dob,
    this.isWorking = false,
    this.dependentsCount = 0,
    this.currencyCode = 'EGP',
    required this.createdAt,
    this.phoneNumber,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map, {String? phone}) {
    return UserProfile(
      userId: map['user_id'] as String,
      username: map['username'] as String,
      email: map['email'] as String,
      firstName: map['first_name'] as String,
      secondName: map['second_name'] as String,
      dob: DateTime.parse(map['dob'] as String),
      isWorking: map['is_working'] as bool? ?? false,
      dependentsCount: (map['dependents_count'] as num?)?.toInt() ?? 0,
      currencyCode: map['currency_code'] as String? ?? 'EGP',
      createdAt: DateTime.parse(map['created_at'] as String),
      phoneNumber: phone,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'username': username,
      'email': email,
      'first_name': firstName,
      'second_name': secondName,
      'dob': dob.toIso8601String().split('T').first,
      'is_working': isWorking,
      'dependents_count': dependentsCount,
      'currency_code': currencyCode,
    };
  }
}
