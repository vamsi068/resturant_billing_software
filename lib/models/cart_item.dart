import 'product.dart';

class CartItem {
  Product product;
  int qty;
  final bool isLoyaltyFree;
  final String? loyaltyMobile;
  final int? loyaltyMilestone;

  CartItem({
    required this.product,
    this.qty = 1,
    this.isLoyaltyFree = false,
    this.loyaltyMobile,
    this.loyaltyMilestone,
  });

  double get unitPrice => isLoyaltyFree ? 0.0 : product.price;
  double get originalPrice => product.price;
  double get totalPrice => unitPrice * qty;

  Map<String, dynamic> toMap() {
    return {
      'id': product.id,
      'name': product.name,
      'category': product.category,
      'price': unitPrice,
      'original_price': originalPrice,
      'qty': qty,
      'total': totalPrice,
      'is_loyalty_free': isLoyaltyFree,
      if (loyaltyMobile != null) 'loyalty_mobile': loyaltyMobile,
      if (loyaltyMilestone != null) 'loyalty_milestone': loyaltyMilestone,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product(
        id: map['id'] ?? 0,
        name: map['name'] ?? '',
        category: map['category'] ?? '',
        price: (map['price'] is num) ? (map['price'] as num).toDouble() : (map['original_price'] is num) ? (map['original_price'] as num).toDouble() : 0.0,
      ),
      qty: map['qty'] ?? 1,
      isLoyaltyFree: map['is_loyalty_free'] == true,
      loyaltyMobile: map['loyalty_mobile'],
      loyaltyMilestone: map['loyalty_milestone'],
    );
  }
}
