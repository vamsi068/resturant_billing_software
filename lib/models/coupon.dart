class CouponModel {
  final int? id;
  String code;
  double discount;
  double minOrder;
  String? expiryDate;
  String status; // Active, Inactive, Expired, Used
  String? targetMobile; // Tied to specific customer
  int notifyCount; // How many times customer was notified
  bool isUsed;
  String? occasion; // e.g. 'Welcome 10%', 'Diwali Offer'

  CouponModel({
    this.id,
    required this.code,
    required this.discount,
    this.minOrder = 0.0,
    this.expiryDate,
    this.status = 'Active',
    this.targetMobile,
    this.notifyCount = 0,
    this.isUsed = false,
    this.occasion,
  });

  bool get isActive => status == 'Active' && !isUsed && !isExpired;

  bool get isExpired {
    if (expiryDate == null || expiryDate!.isEmpty) return false;
    final exp = DateTime.tryParse(expiryDate!);
    if (exp == null) return false;
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    return exp.isBefore(todayMidnight);
  }

  int get daysUntilExpiry {
    if (expiryDate == null || expiryDate!.isEmpty) return 999;
    final exp = DateTime.tryParse(expiryDate!);
    if (exp == null) return 999;
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    return exp.difference(todayMidnight).inDays;
  }

  bool isExpiringWithin(int days) {
    if (isExpired || isUsed || status != 'Active') return false;
    final remaining = daysUntilExpiry;
    return remaining >= 0 && remaining <= days;
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'discount': discount,
      'min_order': minOrder,
      if (expiryDate != null) 'expiry_date': expiryDate,
      'status': status,
      if (targetMobile != null) 'target_mobile': targetMobile,
      'notify_count': notifyCount,
      'is_used': isUsed,
      if (occasion != null) 'occasion': occasion,
    };
  }

  factory CouponModel.fromMap(Map<String, dynamic> map) {
    return CouponModel(
      id: map['id'] as int?,
      code: map['code'] ?? '',
      discount: (map['discount'] is num) ? (map['discount'] as num).toDouble() : double.tryParse(map['discount'].toString()) ?? 10.0,
      minOrder: (map['min_order'] is num) ? (map['min_order'] as num).toDouble() : (map['minOrder'] is num) ? (map['minOrder'] as num).toDouble() : 0.0,
      expiryDate: map['expiry_date'] ?? map['expiry'],
      status: map['status'] ?? 'Active',
      targetMobile: map['target_mobile'] ?? map['mobile'],
      notifyCount: (map['notify_count'] is num) ? (map['notify_count'] as num).toInt() : 0,
      isUsed: map['is_used'] == true,
      occasion: map['occasion'] as String?,
    );
  }
}
