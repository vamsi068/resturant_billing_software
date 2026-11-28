class CustomerModel {
  final int? id;
  String name;
  final String mobile;
  String email;
  String notes;
  int ordersCount;
  double totalSpent;
  DateTime? lastVisit;

  CustomerModel({
    this.id,
    required this.name,
    required this.mobile,
    this.email = '',
    this.notes = '',
    this.ordersCount = 0,
    this.totalSpent = 0.0,
    this.lastVisit,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'mobile': mobile,
      if (email.isNotEmpty) 'email': email,
      if (notes.isNotEmpty) 'notes': notes,
      'orders_count': ordersCount,
      'total_spent': totalSpent,
      if (lastVisit != null) 'last_visit': lastVisit!.toIso8601String(),
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id'] as int?,
      name: map['name'] ?? '',
      mobile: map['mobile'] ?? '',
      email: map['email'] ?? '',
      notes: map['notes'] ?? '',
      ordersCount: map['orders_count'] ?? map['orders'] ?? 0,
      totalSpent: (map['total_spent'] is num)
          ? (map['total_spent'] as num).toDouble()
          : (map['spent'] is num)
              ? (map['spent'] as num).toDouble()
              : 0.0,
      lastVisit: map['last_visit'] != null ? DateTime.tryParse(map['last_visit']) : null,
    );
  }
}
