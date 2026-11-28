class PurchaseItem {
  final String id;
  String item;
  double qty;
  String unit;
  double unitPrice;
  double total;
  String supplier;
  String purchaseDate;
  String? expiryDate;
  String paymentStatus; // Paid, Pending
  String image;

  PurchaseItem({
    required this.id,
    required this.item,
    required this.qty,
    this.unit = 'kg',
    this.unitPrice = 0.0,
    required this.total,
    this.supplier = '',
    required this.purchaseDate,
    this.expiryDate,
    this.paymentStatus = 'Paid',
    this.image = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item': item,
      'qty': qty,
      'unit': unit,
      'unit_price': unitPrice,
      'total': total,
      'supplier': supplier,
      'purchase_date': purchaseDate,
      if (expiryDate != null) 'expiry_date': expiryDate,
      'payment_status': paymentStatus,
      if (image.isNotEmpty) 'image_url': image,
    };
  }

  Map<String, dynamic> toBaseSupabaseMap() {
    return {
      'id': id,
      'item': item,
      'qty': qty,
      'unit': unit,
      'unit_price': unitPrice,
      'total': total,
      'supplier': supplier,
      'purchase_date': purchaseDate,
      if (expiryDate != null) 'expiry_date': expiryDate,
      'payment_status': paymentStatus,
    };
  }

  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(
      id: map['id']?.toString() ?? '',
      item: map['item']?.toString() ?? '',
      qty: (map['qty'] is num) ? (map['qty'] as num).toDouble() : double.tryParse(map['qty'].toString()) ?? 1.0,
      unit: map['unit']?.toString() ?? 'kg',
      unitPrice: (map['unit_price'] is num) ? (map['unit_price'] as num).toDouble() : 0.0,
      total: (map['total'] is num)
          ? (map['total'] as num).toDouble()
          : (map['price'] is num)
              ? (map['price'] as num).toDouble()
              : 0.0,
      supplier: map['supplier']?.toString() ?? '',
      purchaseDate: map['purchase_date']?.toString() ?? map['date']?.toString() ?? '',
      expiryDate: map['expiry_date']?.toString(),
      paymentStatus: map['payment_status']?.toString() ?? 'Paid',
      image: map['image_url']?.toString() ?? map['image']?.toString() ?? '',
    );
  }
}
