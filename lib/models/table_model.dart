class RestaurantTable {
  final int? id;
  final String name;
  String status; // Available, Occupied, Reserved
  int seats;
  String notes;

  RestaurantTable({
    this.id,
    required this.name,
    this.status = 'Available',
    this.seats = 4,
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'status': status,
      'seats': seats,
      'notes': notes,
    };
  }

  factory RestaurantTable.fromMap(Map<String, dynamic> map) {
    return RestaurantTable(
      id: map['id'] as int?,
      name: map['name'] ?? '',
      status: map['status'] ?? 'Available',
      seats: map['seats'] ?? 4,
      notes: map['notes'] ?? '',
    );
  }
}
