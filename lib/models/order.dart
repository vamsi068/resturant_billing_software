import 'cart_item.dart';

class OrderModel {
  final String id;
  final String date;
  final String time;
  final String mode; // Dine In, Takeaway, Delivery
  final String table;
  final String customerName;
  final String customerMobile;
  final List<CartItem> items;
  final double subtotal;
  final double discount;
  final double cgst;
  final double sgst;
  final double total;
  final String status;
  final Map<String, dynamic>? loyaltyReward;

  OrderModel({
    required this.id,
    required this.date,
    required this.time,
    required this.mode,
    this.table = '—',
    this.customerName = 'Walk-in Customer',
    this.customerMobile = '',
    required this.items,
    required this.subtotal,
    this.discount = 0.0,
    this.cgst = 0.0,
    this.sgst = 0.0,
    required this.total,
    this.status = 'Paid',
    this.loyaltyReward,
  });

  int get totalQty => items.fold(0, (sum, i) => sum + i.qty);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'order_date': date,
      'order_time': time,
      'mode': mode,
      'table_number': table,
      'customer_name': customerName,
      'customer_mobile': customerMobile,
      'subtotal': subtotal,
      'discount': discount,
      'cgst': cgst,
      'sgst': sgst,
      'total': total,
      'status': status,
      'items': items.map((x) => x.toMap()).toList(),
      if (loyaltyReward != null) 'loyalty_reward': loyaltyReward,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    List<CartItem> parsedItems = [];
    if (map['items'] != null && map['items'] is List) {
      parsedItems = (map['items'] as List)
          .map((i) => CartItem.fromMap(Map<String, dynamic>.from(i)))
          .toList();
    }

    return OrderModel(
      id: map['id']?.toString() ?? '',
      date: map['order_date']?.toString() ?? map['date']?.toString() ?? '',
      time: map['order_time']?.toString() ?? map['time']?.toString() ?? '',
      mode: map['mode']?.toString() ?? 'Dine In',
      table: map['table_number']?.toString() ?? map['table']?.toString() ?? '—',
      customerName: map['customer_name']?.toString() ?? map['customerName']?.toString() ?? 'Walk-in Customer',
      customerMobile: map['customer_mobile']?.toString() ?? map['mobile']?.toString() ?? '',
      items: parsedItems,
      subtotal: (map['subtotal'] is num) ? (map['subtotal'] as num).toDouble() : 0.0,
      discount: (map['discount'] is num) ? (map['discount'] as num).toDouble() : 0.0,
      cgst: (map['cgst'] is num) ? (map['cgst'] as num).toDouble() : 0.0,
      sgst: (map['sgst'] is num) ? (map['sgst'] as num).toDouble() : 0.0,
      total: (map['total'] is num) ? (map['total'] as num).toDouble() : 0.0,
      status: map['status']?.toString() ?? 'Paid',
      loyaltyReward: map['loyalty_reward'] != null ? Map<String, dynamic>.from(map['loyalty_reward']) : null,
    );
  }
}
