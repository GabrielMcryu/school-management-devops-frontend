class Student {
  final int? id;
  final String firstName;
  final String lastName;
  final String email;
  final String enrollmentNumber;
  final DateTime? dateOfBirth;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Student({
    this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.enrollmentNumber,
    this.dateOfBirth,
    this.createdAt,
    this.updatedAt,
  });

  String get fullName => '$firstName $lastName';

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as int?,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      enrollmentNumber: json['enrollment_number'] as String? ?? '',
      dateOfBirth: _parseDate(json['date_of_birth']),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'enrollment_number': enrollmentNumber,
      'date_of_birth': dateOfBirth == null
          ? null
          : '${dateOfBirth!.year.toString().padLeft(4, '0')}-'
              '${dateOfBirth!.month.toString().padLeft(2, '0')}-'
              '${dateOfBirth!.day.toString().padLeft(2, '0')}',
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String && value.isEmpty) return null;
    return DateTime.tryParse(value.toString());
  }
}
