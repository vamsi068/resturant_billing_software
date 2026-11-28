class InventoryItem {
  final int? id;
  String name;
  double qty;
  String unit;
  double reorderLevel;
  String image;

  InventoryItem({
    this.id,
    required this.name,
    required this.qty,
    required this.unit,
    this.reorderLevel = 3.0,
    this.image = '',
  });

  bool get isLowStock => qty <= reorderLevel;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'qty': qty,
      'unit': unit,
      'reorder_level': reorderLevel,
      if (image.isNotEmpty) 'image_url': image,
    };
  }

  Map<String, dynamic> toBaseSupabaseMap() {
    return {
      'name': name,
      'qty': qty,
      'unit': unit,
      'reorder_level': reorderLevel,
    };
  }

  factory InventoryItem.fromMap(Map<String, dynamic> map) {
    return InventoryItem(
      id: map['id'] is num ? (map['id'] as num).toInt() : int.tryParse(map['id']?.toString() ?? ''),
      name: map['name']?.toString() ?? '',
      qty: (map['qty'] is num) ? (map['qty'] as num).toDouble() : double.tryParse(map['qty'].toString()) ?? 0.0,
      unit: map['unit']?.toString() ?? 'kg',
      reorderLevel: (map['reorder_level'] is num)
          ? (map['reorder_level'] as num).toDouble()
          : (map['reorder'] is num)
              ? (map['reorder'] as num).toDouble()
              : 3.0,
      image: map['image_url']?.toString() ?? map['image']?.toString() ?? '',
    );
  }
}
