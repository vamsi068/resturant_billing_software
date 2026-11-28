class StaffLoginAlert {
  final String id;
  final String staffName;
  final String staffEmail;
  final String staffRole;
  final DateTime loginAt;
  bool isRead;

  StaffLoginAlert({
    required this.id,
    required this.staffName,
    required this.staffEmail,
    required this.staffRole,
    required this.loginAt,
    this.isRead = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'staff_name': staffName,
      'staff_email': staffEmail,
      'staff_role': staffRole,
      'login_at': loginAt.toIso8601String(),
      'is_read': isRead,
    };
  }

  factory StaffLoginAlert.fromMap(Map<String, dynamic> map) {
    return StaffLoginAlert(
      id: map['id']?.toString() ?? '',
      staffName: map['staff_name']?.toString() ?? '',
      staffEmail: map['staff_email']?.toString() ?? '',
      staffRole: map['staff_role']?.toString() ?? '',
      loginAt: DateTime.tryParse(map['login_at']?.toString() ?? '') ?? DateTime.now(),
      isRead: map['is_read'] == true,
    );
  }
}
