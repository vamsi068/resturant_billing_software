class InventoryUsageLog {
  final String id;
  final String itemName;
  final double usedQty;
  final double previousQty;
  final double balanceQty;
  final String unit;
  final DateTime usedAt;

  InventoryUsageLog({
    required this.id,
    required this.itemName,
    required this.usedQty,
    required this.previousQty,
    required this.balanceQty,
    required this.unit,
    required this.usedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_name': itemName,
      'used_qty': usedQty,
      'previous_qty': previousQty,
      'balance_qty': balanceQty,
      'unit': unit,
      'used_at': usedAt.toIso8601String(),
    };
  }

  factory InventoryUsageLog.fromMap(Map<String, dynamic> map) {
    return InventoryUsageLog(
      id: map['id']?.toString() ?? '',
      itemName: map['item_name']?.toString() ?? '',
      usedQty: (map['used_qty'] is num)
          ? (map['used_qty'] as num).toDouble()
          : double.tryParse(map['used_qty']?.toString() ?? '0') ?? 0.0,
      previousQty: (map['previous_qty'] is num)
          ? (map['previous_qty'] as num).toDouble()
          : double.tryParse(map['previous_qty']?.toString() ?? '0') ?? 0.0,
      balanceQty: (map['balance_qty'] is num)
          ? (map['balance_qty'] as num).toDouble()
          : double.tryParse(map['balance_qty']?.toString() ?? '0') ?? 0.0,
      unit: map['unit']?.toString() ?? 'kg',
      usedAt: DateTime.tryParse(map['used_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
