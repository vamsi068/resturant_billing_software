class PosScreenMeta {
  final int index;
  final String key;
  final String title;

  const PosScreenMeta({
    required this.index,
    required this.key,
    required this.title,
  });
}

class PosScreens {
  static const List<PosScreenMeta> all = [
    PosScreenMeta(index: 0, key: 'dashboard', title: 'Dashboard'),
    PosScreenMeta(index: 1, key: 'billing', title: 'Billing'),
    PosScreenMeta(index: 2, key: 'orders', title: 'Orders'),
    PosScreenMeta(index: 3, key: 'tables', title: 'Tables'),
    PosScreenMeta(index: 4, key: 'menu', title: 'Menu'),
    PosScreenMeta(index: 5, key: 'inventory', title: 'Inventory'),
    PosScreenMeta(index: 6, key: 'purchases', title: 'Purchases'),
    PosScreenMeta(index: 7, key: 'reports', title: 'Reports'),
    PosScreenMeta(index: 8, key: 'customers', title: 'Customers'),
    PosScreenMeta(index: 9, key: 'staff', title: 'Staff'),
    PosScreenMeta(index: 10, key: 'coupons', title: 'Coupons'),
    PosScreenMeta(index: 11, key: 'settings', title: 'Settings'),
  ];

  static String keyAt(int index) {
    if (index >= 0 && index < all.length) {
      return all[index].key;
    }
    return 'billing';
  }

  static String titleAt(int index) {
    if (index >= 0 && index < all.length) {
      return all[index].title;
    }
    return 'POS';
  }
}

class StaffMember {
  final int? id;
  String name;
  String email;
  String phone;
  String role; // Admin, Manager, Cashier, Chef, Kitchen Staff, Server, Waiter
  String status; // Present, On Leave, Active, Inactive
  String shift;
  double salary;
  String loginId;
  String password;
  bool hasRealEmail;
  List<String> permissions;

  StaffMember({
    this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.role = 'Cashier',
    this.status = 'Present',
    this.shift = '10 AM – 6 PM',
    this.salary = 0.0,
    this.loginId = '',
    this.password = '',
    bool? hasRealEmail,
    List<String>? permissions,
  })  : hasRealEmail = hasRealEmail ?? email.trim().isNotEmpty,
        permissions = permissions ?? defaultPermissionsForRole(role);

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  bool hasPermission(String perm) {
    if (isAdmin) return true;
    return permissions.contains(perm);
  }

  static List<String> defaultPermissionsForRole(String role) {
    switch (role.trim().toLowerCase()) {
      case 'admin':
        return PosScreens.all.map((s) => s.key).toList();
      case 'manager':
        return ['dashboard', 'billing', 'orders', 'tables', 'menu', 'inventory', 'purchases', 'customers', 'coupons'];
      case 'cashier':
        return ['billing', 'orders', 'tables', 'menu', 'customers'];
      case 'waiter':
      case 'server':
        return ['tables', 'menu', 'orders'];
      case 'chef':
      case 'kitchen staff':
        return ['orders', 'menu', 'inventory'];
      default:
        return ['billing', 'orders', 'tables', 'menu'];
    }
  }

  String get effectiveEmail {
    if (email.trim().isNotEmpty) return email.trim();
    if (loginId.contains('@')) return loginId.trim();
    final handle = (loginId.trim().isNotEmpty ? loginId.trim() : name.trim().toLowerCase().replaceAll(RegExp(r'[^a-zA-Z0-9]'), ''));
    return '${handle.isNotEmpty ? handle : 'staff'}@sritabemashou.com';
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'email': email.trim(),
      'phone': phone,
      'role': role,
      'status': status,
      'shift': shift,
      'salary': salary,
      'login_id': loginId.trim().isNotEmpty ? loginId.trim() : email.trim(),
      'password': password,
      'permissions': permissions,
    };
  }

  Map<String, dynamic> toBasicSupabaseMap() {
    return {
      'name': name,
      'phone': phone,
      'role': role,
      'status': status,
      'salary': salary,
    };
  }

  factory StaffMember.fromMap(Map<String, dynamic> map) {
    final roleStr = map['role']?.toString() ?? 'Cashier';
    List<String> perms = [];
    if (map['permissions'] is List) {
      perms = (map['permissions'] as List).map((e) => e.toString()).toList();
    } else {
      perms = defaultPermissionsForRole(roleStr);
    }

    final rawName = map['name']?.toString() ?? '';
    final rawEmail = map['email']?.toString().trim() ?? '';
    final rawLogin = map['login_id']?.toString().trim() ?? '';
    final fallbackHandle = rawName.toLowerCase().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final defaultLogin = rawLogin.isNotEmpty
        ? rawLogin
        : (rawEmail.isNotEmpty ? rawEmail : (fallbackHandle.isNotEmpty ? fallbackHandle : 'staff'));
    final resolvedEmail = rawEmail.isNotEmpty
        ? rawEmail
        : (rawLogin.contains('@') ? rawLogin : '$defaultLogin@sritabemashou.com');

    return StaffMember(
      id: map['id'] is num ? (map['id'] as num).toInt() : int.tryParse(map['id']?.toString() ?? ''),
      name: rawName,
      email: resolvedEmail,
      phone: map['phone']?.toString() ?? '',
      role: roleStr,
      status: map['status']?.toString() ?? 'Present',
      shift: map['shift']?.toString() ?? '10 AM – 6 PM',
      salary: (map['salary'] is num) ? (map['salary'] as num).toDouble() : double.tryParse(map['salary']?.toString() ?? '0') ?? 0.0,
      loginId: defaultLogin,
      password: map['password']?.toString() ?? '1234',
      hasRealEmail: rawEmail.isNotEmpty || rawLogin.contains('@'),
      permissions: perms,
    );
  }
}
