import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/table_model.dart';
import '../models/inventory_item.dart';
import '../models/purchase.dart';
import '../models/expense.dart';
import '../models/customer.dart';
import '../models/staff_member.dart';
import '../models/coupon.dart';
import '../models/app_settings.dart';
import '../models/staff_login_alert.dart';
import '../models/staff_records.dart';
import '../models/inventory_usage_log.dart';
import 'default_data.dart';
import 'file_helper.dart';

class SupabaseService extends ChangeNotifier {
  String get supabaseUrl => settings.supabaseUrl.isNotEmpty ? settings.supabaseUrl : 'https://mbsfphrnhxkhmyfuwikf.supabase.co';
  String get supabaseAnonKey => settings.supabaseAnonKey.isNotEmpty ? settings.supabaseAnonKey : 'sb_publishable_ytveWPkydtfsZ8n736IQOw_mIRjSlfK';

  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient? _client;

  // In-Memory App State
  AppSettings settings = AppSettings();
  List<ItemCategory> categories = [];
  List<Product> products = [];
  List<RestaurantTable> tables = [];
  List<CartItem> cart = [];
  List<OrderModel> orders = [];
  List<InventoryItem> inventory = [];
  List<InventoryUsageLog> inventoryUsageLogs = [];
  List<PurchaseItem> purchases = [];
  List<ExpenseItem> expenses = [];
  List<CustomerModel> customers = [];
  List<StaffMember> staff = [];
  List<StaffLoginAlert> staffLoginAlerts = [];
  List<StaffShiftEntry> staffShiftLogs = [];
  List<StaffAttendanceEntry> staffAttendanceLogs = [];
  List<StaffPayoutEntry> staffPayoutLogs = [];
  List<StaffLeaveEntry> staffLeaveLogs = [];
  List<CouponModel> coupons = [];
  List<Map<String, dynamic>> loyaltyRedemptions = [];

  OrderModel? lastSavedBill;
  String activeCategory = 'All';
  String selectedTable = ''; // Empty by default = Direct/Quick bill without selecting table
  String orderMode = 'Dine In'; // Dine In, Takeaway, Delivery
  double discountRate = 10.0;
  String? appliedCouponCode;
  String customerName = '';
  String customerMobile = '';
  int _nextOrderNumber = 4822;

  // Table-Specific Active Carts & Details
  Map<String, List<CartItem>> tableCarts = {};
  Map<String, String> tableCustomerNames = {};
  Map<String, String> tableCustomerMobiles = {};

  // Staff Authentication & Permissions
  StaffMember? currentStaff;
  String lastAuthError = '';
  String lastAuthNotice = '';
  bool lastAuthSucceeded = true;
  bool needsAuthRegistrationHint = false;
  @visibleForTesting
  SupabaseClient? Function()? debugAuthClientFactory;

  bool get isLoggedIn => currentStaff != null;
  bool get isAdmin => currentStaff != null && currentStaff!.isAdmin;
  bool get hasConfiguredAdmin => staff.any((s) => s.isAdmin && s.hasRealEmail);

  int get unreadStaffLoginAlertsCount =>
      isAdmin ? staffLoginAlerts.where((a) => !a.isRead).length : 0;

  bool hasPermission(String perm) {
    if (currentStaff == null) return false;
    return currentStaff!.hasPermission(perm);
  }

  bool canAccessScreen(String screenKey) {
    if (currentStaff == null) return false;
    if (currentStaff!.isAdmin) return true;
    return currentStaff!.hasPermission(screenKey);
  }

  int get firstAllowedScreenIndex {
    for (final screen in PosScreens.all) {
      if (canAccessScreen(screen.key)) {
        return screen.index;
      }
    }
    return 0;
  }

  Future<({bool ok, String message})> _registerUserInSupabaseAuth(StaffMember member) async {
    if (_client == null && debugAuthClientFactory == null) {
      if (_isInitialized) {
        return (
          ok: false,
          message: 'Not connected to Supabase ($_statusMessage). Cannot save user to Supabase Authentication.',
        );
      }
      return (ok: true, message: 'Offline mode: saved locally only.');
    }
    final email = member.effectiveEmail.trim();
    final pass = member.password.trim();
    if (!email.contains('@') || pass.length < 6) {
      return (
        ok: false,
        message: 'Supabase Auth requires a valid email and at least a 6-character password.',
      );
    }
    SupabaseClient? tempClient;
    try {
      // Use AuthFlowType.implicit because a temporary SupabaseClient without
      // gotrueAsyncStorage throws AssertionError under the default PKCE flow.
      tempClient = debugAuthClientFactory?.call() ??
          SupabaseClient(
            supabaseUrl,
            supabaseAnonKey,
            authOptions: const AuthClientOptions(
              autoRefreshToken: false,
              authFlowType: AuthFlowType.implicit,
            ),
          );
      final res = await tempClient.auth.signUp(
        email: email,
        password: pass,
        data: {
          'name': member.name,
          'role': member.role,
        },
      );
      if (res.user == null) {
        return (
          ok: false,
          message: 'Supabase Auth did not create an account for $email.',
        );
      }
      if (res.session == null) {
        return (
          ok: true,
          message:
              'Saved "${member.name}" in staff table & Supabase Auth! Confirmation email sent to $email (confirm email or turn off "Confirm email" in Supabase Auth -> Providers -> Email).',
        );
      }
      return (
        ok: true,
        message: 'Saved "${member.name}" in staff table & Supabase Authentication ($email).',
      );
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      final code = (e.code ?? '').toLowerCase();
      if (msg.contains('already registered') ||
          msg.contains('already exists') ||
          code == 'user_already_exists') {
        return (
          ok: true,
          message: 'Saved "${member.name}" in staff table (already registered in Supabase Authentication: $email).',
        );
      }
      debugPrint('Supabase Auth signUp error for $email: ${e.message} (code: ${e.code})');
      return (ok: false, message: 'Supabase Auth error: ${e.message}');
    } catch (e) {
      debugPrint('Supabase Auth signUp error for $email: $e');
      return (ok: false, message: 'Supabase Auth error: $e');
    } finally {
      try {
        await tempClient?.dispose();
      } catch (_) {}
    }
  }

  Future<String?> createInitialAdmin({
    required String name,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    final cleanPass = password.trim();
    if (cleanName.isEmpty || !cleanEmail.contains('@') || cleanPass.length < 6) {
      return 'Enter name, valid email, and a password of at least 6 characters.';
    }

    final existingUnconfiguredAdmin = staff.indexWhere((s) => s.isAdmin && !s.hasRealEmail);
    final admin = StaffMember(
      id: existingUnconfiguredAdmin >= 0 ? staff[existingUnconfiguredAdmin].id : null,
      name: cleanName,
      email: cleanEmail,
      phone: phone.trim().isNotEmpty
          ? phone.trim()
          : (existingUnconfiguredAdmin >= 0 ? staff[existingUnconfiguredAdmin].phone : ''),
      role: 'Admin',
      status: 'Active',
      loginId: cleanEmail,
      password: cleanPass,
      hasRealEmail: true,
      permissions: PosScreens.all.map((s) => s.key).toList(),
    );

    final authRes = await _registerUserInSupabaseAuth(admin);
    if (!authRes.ok) {
      lastAuthSucceeded = false;
      lastAuthNotice = authRes.message;
      return authRes.message;
    }

    final err = await addOrUpdateStaff(admin, registerAuth: false);
    lastAuthSucceeded = authRes.ok;
    lastAuthNotice = authRes.message;
    if (err != null) return err;

    if (_client != null) {
      try {
        await _client!.auth.signInWithPassword(email: cleanEmail, password: cleanPass);
      } catch (_) {}
    }
    currentStaff = staff.firstWhere(
      (s) => s.effectiveEmail.toLowerCase() == cleanEmail.toLowerCase(),
      orElse: () => admin,
    );
    needsAuthRegistrationHint = false;
    await _saveToLocalCache();
    notifyListeners();
    return null;
  }

  bool login(String identifier, String password) {
    final cleanId = identifier.trim().toLowerCase();
    final cleanPass = password.trim();
    if (cleanId.isEmpty || cleanPass.isEmpty) return false;

    final found = staff.firstWhere(
      (s) =>
          (s.effectiveEmail.toLowerCase() == cleanId ||
              s.email.trim().toLowerCase() == cleanId ||
              s.loginId.trim().toLowerCase() == cleanId) &&
          s.password == cleanPass,
      orElse: () => StaffMember(name: '', loginId: '', password: ''),
    );
    if (found.name.isNotEmpty) {
      currentStaff = found;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> loginWithAlert(String identifier, String password) async {
    lastAuthError = '';
    needsAuthRegistrationHint = false;
    final cleanId = identifier.trim().toLowerCase();
    final cleanPass = password.trim();
    if (cleanId.isEmpty || cleanPass.isEmpty) {
      lastAuthError = 'Please enter your email and password.';
      return false;
    }

    bool authVerified = false;
    String? authErrorMsg;
    User? authUser;

    // 1. Authenticate against Supabase Auth when using email
    if (_client != null && cleanId.contains('@')) {
      try {
        final res = await _client!.auth.signInWithPassword(
          email: cleanId,
          password: cleanPass,
        );
        if (res.user != null) {
          authVerified = true;
          authUser = res.user;
        }
      } catch (e) {
        authErrorMsg = e.toString();
        debugPrint('Supabase Auth signIn error: $e');
      }
    }

    // 2. Load staff profile from staff table (refresh from Supabase if needed)
    if (_client != null && staff.isEmpty) {
      await syncAllFromSupabase();
    }

    StaffMember? matchedProfile;
    for (final s in staff) {
      final emailMatch = s.effectiveEmail.toLowerCase() == cleanId ||
          s.email.trim().toLowerCase() == cleanId ||
          s.loginId.trim().toLowerCase() == cleanId;
      if (!emailMatch) continue;
      if (authVerified || s.password == cleanPass) {
        matchedProfile = s;
        break;
      }
    }

    // If verified in Supabase Auth, also match by metadata name / unconfigured Admin row in staff table
    if (matchedProfile == null && authVerified && authUser != null) {
      final metaName = authUser.userMetadata?['name']?.toString().trim().toLowerCase() ?? '';
      final emailLocal = cleanId.split('@').first;
      for (final s in staff) {
        final sName = s.name.trim().toLowerCase();
        if ((metaName.isNotEmpty && sName == metaName) || sName == emailLocal) {
          s.email = cleanId;
          s.loginId = cleanId;
          s.password = cleanPass;
          s.hasRealEmail = true;
          matchedProfile = s;
          break;
        }
      }
      if (matchedProfile == null && !hasConfiguredAdmin) {
        final unlinkedAdminIdx = staff.indexWhere((s) => s.isAdmin && !s.hasRealEmail);
        if (unlinkedAdminIdx >= 0) {
          final admin = staff[unlinkedAdminIdx];
          admin.email = cleanId;
          admin.loginId = cleanId;
          admin.password = cleanPass;
          admin.hasRealEmail = true;
          matchedProfile = admin;
        }
      }
      if (matchedProfile != null) {
        await addOrUpdateStaff(matchedProfile);
      }
    }

    if (matchedProfile == null) {
      if (authErrorMsg != null && authErrorMsg.toLowerCase().contains('email not confirmed')) {
        lastAuthError =
            'Email not confirmed in Supabase Auth. Check your inbox or turn off "Confirm email" in Supabase -> Authentication -> Providers -> Email.';
      } else {
        needsAuthRegistrationHint = true;
        lastAuthError =
            'Invalid email/password or account not yet registered in Supabase Authentication & staff table.';
      }
      notifyListeners();
      return false;
    }

    currentStaff = matchedProfile;

    if (!matchedProfile.isAdmin) {
      final alert = StaffLoginAlert(
        id: 'LGN-${DateTime.now().millisecondsSinceEpoch}',
        staffName: matchedProfile.name,
        staffEmail: matchedProfile.effectiveEmail,
        staffRole: matchedProfile.role,
        loginAt: DateTime.now(),
        isRead: false,
      );
      staffLoginAlerts.insert(0, alert);
      if (_client != null) {
        try {
          await _client!.from('staff_login_alerts').upsert(alert.toMap());
        } catch (e) {
          debugPrint('Staff login alert Supabase insert: $e');
        }
      }
      await _saveToLocalCache();
    }

    notifyListeners();
    return true;
  }

  Future<void> markAllStaffLoginAlertsRead() async {
    for (final a in staffLoginAlerts) {
      a.isRead = true;
    }
    if (_client != null) {
      try {
        await _client!.from('staff_login_alerts').update({'is_read': true}).eq('is_read', false);
      } catch (e) {
        debugPrint('Mark staff alerts read error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<String?> updateAdminCredentials({String? email, String? password}) async {
    final adminIdx = staff.indexWhere((s) => s.isAdmin);
    if (adminIdx < 0) return 'Admin profile not found in staff table.';
    final admin = staff[adminIdx];
    if (email != null && email.trim().isNotEmpty) {
      admin.email = email.trim();
      admin.loginId = email.trim();
    }
    if (password != null && password.trim().isNotEmpty) {
      if (password.trim().length < 6) {
        return 'Password must be at least 6 characters.';
      }
      admin.password = password.trim();
    }
    final err = await addOrUpdateStaff(admin);
    if (_client != null) {
      try {
        await _client!.auth.updateUser(
          UserAttributes(
            email: email != null && email.trim().isNotEmpty ? email.trim() : null,
            password: password != null && password.trim().isNotEmpty ? password.trim() : null,
          ),
        );
      } catch (e) {
        debugPrint('Supabase Auth updateUser: $e');
      }
    }
    return err;
  }

  void logout() {
    currentStaff = null;
    try {
      _client?.auth.signOut();
    } catch (_) {}
    notifyListeners();
  }

  bool _isConnected = false;
  bool _tablesExist = false;
  String _statusMessage = 'Initializing...';
  bool _isInitialized = false;

  bool get isConnected => _isConnected;
  bool get tablesExist => _tablesExist;
  String get statusMessage => _statusMessage;
  SupabaseClient? get client => _client;

  // Expiring Coupons Helper (< 7 days)
  List<CouponModel> get expiringCouponsWithin7Days => coupons.where((c) => c.isExpiringWithin(7)).toList();
  int get expiringCouponsCount => expiringCouponsWithin7Days.length;

  /// Categories that actually have at least one dish in the current menu (`products`),
  /// always starting with 'All'. Any category with 0 dishes is excluded.
  List<ItemCategory> get activeCategories {
    final allCat = categories.firstWhere(
      (c) => c.name.trim().toLowerCase() == 'all',
      orElse: () => ItemCategory(name: 'All', icon: '▦', displayOrder: 0),
    );

    final result = <ItemCategory>[allCat];
    final addedLower = <String>{'all'};

    final productCounts = <String, int>{};
    final originalNames = <String, String>{};
    for (final p in products) {
      final key = p.category.trim().toLowerCase();
      if (key.isEmpty) continue;
      productCounts[key] = (productCounts[key] ?? 0) + 1;
      originalNames.putIfAbsent(key, () => p.category.trim());
    }

    for (final cat in categories) {
      final key = cat.name.trim().toLowerCase();
      if (key.isEmpty || addedLower.contains(key)) continue;
      if ((productCounts[key] ?? 0) > 0) {
        result.add(cat);
        addedLower.add(key);
      }
    }

    for (final entry in productCounts.entries) {
      if (entry.value > 0 && !addedLower.contains(entry.key)) {
        final displayName = originalNames[entry.key] ?? entry.key;
        final sample = products.firstWhere(
          (p) => p.category.trim().toLowerCase() == entry.key,
        );
        result.add(ItemCategory(
          name: displayName,
          icon: sample.emoji.isNotEmpty ? sample.emoji : '🍽️',
          image: sample.image.startsWith('http') ? sample.image : null,
          displayOrder: result.length,
        ));
        addedLower.add(entry.key);
      }
    }

    return result;
  }

  // Cart Calculations
  double get subtotal => cart.fold(0.0, (sum, item) => sum + item.totalPrice);
  double get discountAmount => subtotal * (discountRate / 100.0);
  double get taxableAmount => (subtotal - discountAmount) > 0 ? (subtotal - discountAmount) : 0.0;
  double get cgstAmount => taxableAmount * (settings.cgstRate / 100.0);
  double get sgstAmount => taxableAmount * (settings.sgstRate / 100.0);
  double get totalBeforeRound => taxableAmount + cgstAmount + sgstAmount;
  int get grandTotalRounded => totalBeforeRound.round();
  double get roundOff => grandTotalRounded - totalBeforeRound;

  // Initialisation
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // 1. Load Local Fallback Data First so UI is immediately fast and responsive
    _loadLocalDefaults();
    await _loadFromLocalCache();

    // 2. Initialize Supabase
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      _isConnected = true;
      _statusMessage = 'Connected to Supabase';
      notifyListeners();

      // 3. Fetch remote data from Supabase
      await syncAllFromSupabase();

      // 4. Setup Realtime Subscription
      _setupRealtimeSubscription();
    } catch (e) {
      _isConnected = false;
      _statusMessage = 'Offline / Local Mode (${e.toString()})';
      debugPrint('Supabase init error: $e');
      notifyListeners();
    }
  }

  void _setupRealtimeSubscription() {
    if (_client == null) return;
    try {
      _client!.channel('public-restaurant-channel').onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        callback: (payload) {
          debugPrint('Supabase Realtime Change detected: ${payload.eventType} on ${payload.table}');
          syncAllFromSupabase();
        },
      ).subscribe();
    } catch (e) {
      debugPrint('Realtime subscription error: $e');
    }
  }

  void _loadLocalDefaults() {
    categories = DefaultData.getCategories();
    products = [];
    tables = DefaultData.getTables();
    inventory = [];
    purchases = [];
    staff = [];
    coupons = DefaultData.getCoupons();
    discountRate = settings.defaultDiscount;
    orderMode = settings.defaultOrderMode;
  }

  // Sync Everything from Supabase
  Future<void> syncAllFromSupabase() async {
    if (_client == null) return;
    bool foundAnyTable = false;
    try {
      // 1. Sync Settings
      try {
        final res = await _client!.from('settings').select().eq('id', 'main').maybeSingle();
        foundAnyTable = true;
        if (res != null) {
          settings = AppSettings.fromMap(res);
          if (appliedCouponCode == null) {
            discountRate = settings.defaultDiscount;
          }
          orderMode = settings.defaultOrderMode;
        }
      } catch (e) {
        debugPrint('Settings table sync: $e');
        if (e.toString().contains('PGRST205') || e.toString().contains('schema cache')) {
          _tablesExist = false;
        }
      }

      // 2. Sync Categories
      try {
        final res = await _client!.from('categories').select().order('display_order');
        foundAnyTable = true;
        if (res.isNotEmpty) {
          categories = (res as List).map((c) => ItemCategory.fromMap(c)).toList();
        } else {
          // If Supabase categories table is empty, auto-seed default categories
          debugPrint('Categories table empty in Supabase, auto-seeding...');
          await _seedDefaultCategories();
        }
      } catch (e) {
        debugPrint('Categories table sync: $e');
      }

      // 3. Sync Menu Items strictly from Supabase menu_items table
      try {
        final previousVariantsById = <int, List<ProductVariant>>{
          for (final p in products)
            if (p.variants.isNotEmpty) p.id: p.variants,
        };
        final res = await _client!.from('menu_items').select().order('id');
        foundAnyTable = true;
        products = (res as List).map((p) {
          final hydrated = _hydrateProductFromMenuItemsRow(p as Map<String, dynamic>);
          if (hydrated.variants.isEmpty && previousVariantsById.containsKey(hydrated.id)) {
            return hydrated.copyWith(variants: previousVariantsById[hydrated.id]);
          }
          return hydrated;
        }).toList();
      } catch (e) {
        debugPrint('menu_items sync error: $e');
      }

      // 4. Sync Tables
      try {
        final res = await _client!.from('restaurant_tables').select().order('id');
        foundAnyTable = true;
        if (res.isNotEmpty) {
          tables = (res as List).map((t) => RestaurantTable.fromMap(t)).toList();
        }
      } catch (e) {
        debugPrint('Tables sync: $e');
      }

      // 5. Sync Orders
      try {
        final res = await _client!.from('orders').select().order('created_at', ascending: false);
        foundAnyTable = true;
        if (res.isNotEmpty) {
          orders = (res as List).map((o) => OrderModel.fromMap(o)).toList();
          if (orders.isNotEmpty) {
            final lastId = orders.first.id;
            final numPart = int.tryParse(lastId.replaceAll(RegExp(r'\D'), ''));
            if (numPart != null && numPart >= _nextOrderNumber) {
              _nextOrderNumber = numPart + 1;
            }
          }
        }
      } catch (e) {
        debugPrint('Orders sync: $e');
      }

      // 6. Sync Inventory strictly from Supabase inventory table
      try {
        final previousImages = <String, String>{
          for (final item in inventory)
            if (item.image.trim().isNotEmpty)
              item.name.trim().toLowerCase(): item.image.trim(),
        };
        final res = await _client!.from('inventory').select().order('name');
        foundAnyTable = true;
        inventory = (res as List).map((i) {
          final parsed = InventoryItem.fromMap(i);
          if (parsed.image.isEmpty) {
            final cachedImg = previousImages[parsed.name.trim().toLowerCase()];
            if (cachedImg != null) parsed.image = cachedImg;
          }
          return parsed;
        }).toList();
      } catch (e) {
        debugPrint('Inventory sync: $e');
      }

      // 7. Sync Purchases strictly from Supabase purchases table (newest first)
      try {
        final previousPurchaseImages = <String, String>{
          for (final p in purchases)
            if (p.image.trim().isNotEmpty) p.id: p.image.trim(),
        };
        final res = await _client!
            .from('purchases')
            .select()
            .order('purchase_date', ascending: false)
            .order('created_at', ascending: false);
        foundAnyTable = true;
        purchases = (res as List).map((p) {
          final parsed = PurchaseItem.fromMap(p);
          if (parsed.image.isEmpty) {
            final cachedImg = previousPurchaseImages[parsed.id];
            if (cachedImg != null) parsed.image = cachedImg;
          }
          return parsed;
        }).toList();
      } catch (e) {
        debugPrint('Purchases sync: $e');
      }

      // 7b. Sync Inventory Usage Logs (best effort if table exists)
      try {
        final res = await _client!
            .from('inventory_usage_logs')
            .select()
            .order('used_at', ascending: false);
        inventoryUsageLogs = (res as List)
            .map((u) => InventoryUsageLog.fromMap(u as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Inventory usage logs sync: $e');
      }

      // If inventory table is initially empty but purchases exist in DB, populate inventory from purchases
      if (inventory.isEmpty && purchases.isNotEmpty) {
        final aggregated = <String, InventoryItem>{};
        for (final p in purchases) {
          final key = p.item.trim().toLowerCase();
          if (key.isEmpty) continue;
          if (aggregated.containsKey(key)) {
            aggregated[key]!.qty += p.qty;
            if (aggregated[key]!.image.isEmpty && p.image.trim().isNotEmpty) {
              aggregated[key]!.image = p.image.trim();
            }
          } else {
            aggregated[key] = InventoryItem(
              name: p.item.trim(),
              qty: p.qty,
              unit: p.unit.trim().isNotEmpty ? p.unit.trim() : 'kg',
              image: p.image.trim(),
            );
          }
        }
        for (final inv in aggregated.values) {
          try {
            Map<String, dynamic> saved;
            try {
              saved = await _client!
                  .from('inventory')
                  .upsert(inv.toMap(), onConflict: 'name')
                  .select()
                  .single();
            } catch (_) {
              saved = await _client!
                  .from('inventory')
                  .upsert(inv.toBaseSupabaseMap(), onConflict: 'name')
                  .select()
                  .single();
            }
            final parsed = InventoryItem.fromMap(saved);
            if (parsed.image.isEmpty && inv.image.isNotEmpty) {
              parsed.image = inv.image;
            }
            inventory.add(parsed);
          } catch (e) {
            debugPrint('Initial inventory backfill error for ${inv.name}: $e');
            inventory.add(inv);
          }
        }
      }

      // 8. Sync Expenses
      try {
        final res = await _client!.from('expenses').select().order('expense_date', ascending: false);
        foundAnyTable = true;
        if (res.isNotEmpty) {
          expenses = (res as List).map((e) => ExpenseItem.fromMap(e)).toList();
        }
      } catch (e) {
        debugPrint('Expenses sync: $e');
      }

      // 9. Sync Customers
      try {
        final res = await _client!.from('customers').select().order('name');
        foundAnyTable = true;
        if (res.isNotEmpty) {
          customers = (res as List).map((c) => CustomerModel.fromMap(c)).toList();
        }
      } catch (e) {
        debugPrint('Customers sync: $e');
      }

      // 10. Sync Staff strictly from Supabase staff table (no hardcoded staff)
      try {
        final res = await _client!.from('staff').select().order('id');
        foundAnyTable = true;
          final existingById = {
            for (final s in staff)
              if (s.id != null) s.id!: s,
          };
          final existingByName = {
            for (final s in staff) s.name.trim().toLowerCase(): s,
          };
          staff = (res as List).map((raw) {
            final row = raw as Map<String, dynamic>;
            final parsed = StaffMember.fromMap(row);
            final prev = (parsed.id != null ? existingById[parsed.id!] : null) ??
                existingByName[parsed.name.trim().toLowerCase()];
            if (prev != null) {
              final dbHasEmail = row.containsKey('email') && (row['email']?.toString().trim().isNotEmpty ?? false);
              return StaffMember(
                id: parsed.id,
                name: parsed.name,
                email: dbHasEmail ? parsed.email : prev.email,
                phone: parsed.phone,
                role: parsed.role,
                status: parsed.status,
                shift: row.containsKey('shift') ? parsed.shift : prev.shift,
                salary: parsed.salary,
                loginId: row.containsKey('login_id') && (row['login_id']?.toString().trim().isNotEmpty ?? false)
                    ? parsed.loginId
                    : prev.loginId,
                password: row.containsKey('password') && (row['password']?.toString().trim().isNotEmpty ?? false)
                    ? parsed.password
                    : prev.password,
                hasRealEmail: dbHasEmail || prev.hasRealEmail,
                permissions: row.containsKey('permissions') && row['permissions'] is List
                    ? parsed.permissions
                    : prev.permissions,
              );
            }
            return parsed;
          }).toList();
      } catch (e) {
        debugPrint('Staff sync: $e');
      }

      // 10B. Sync Staff Login Alerts (if table exists in Supabase)
      try {
        final res = await _client!
            .from('staff_login_alerts')
            .select()
            .order('login_at', ascending: false);
        staffLoginAlerts = (res as List)
            .map((a) => StaffLoginAlert.fromMap(a as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Staff login alerts sync: $e');
      }

      // 10C. Sync Staff Shifts, Attendance, Payouts & Leaves (best effort if tables exist)
      try {
        final res = await _client!.from('staff_shifts').select().order('shift_date', ascending: false);
        staffShiftLogs = (res as List).map((e) => StaffShiftEntry.fromMap(e as Map<String, dynamic>)).toList();
      } catch (_) {}
      try {
        final res = await _client!.from('staff_attendance').select().order('attendance_date', ascending: false);
        staffAttendanceLogs = (res as List).map((e) => StaffAttendanceEntry.fromMap(e as Map<String, dynamic>)).toList();
      } catch (_) {}
      try {
        final res = await _client!.from('staff_payouts').select().order('payout_date', ascending: false);
        staffPayoutLogs = (res as List).map((e) => StaffPayoutEntry.fromMap(e as Map<String, dynamic>)).toList();
      } catch (_) {}
      try {
        final res = await _client!.from('staff_leaves').select().order('from_date', ascending: false);
        staffLeaveLogs = (res as List).map((e) => StaffLeaveEntry.fromMap(e as Map<String, dynamic>)).toList();
      } catch (_) {}

      // 11. Sync Coupons
      try {
        final res = await _client!.from('coupons').select().order('code');
        foundAnyTable = true;
        if (res.isNotEmpty) {
          coupons = (res as List).map((c) => CouponModel.fromMap(c)).toList();
        }
      } catch (e) {
        debugPrint('Coupons sync: $e');
      }

      _isConnected = true;
      if (foundAnyTable) {
        _tablesExist = true;
        _statusMessage = 'Connected to Supabase';
      } else {
        _tablesExist = false;
        _statusMessage = 'Tables Missing: Run supabase_schema.sql in Dashboard';
      }
      await _saveToLocalCache();
      notifyListeners();
    } catch (e) {
      debugPrint('Sync all error: $e');
    }
  }

  // Upload Product Image (Storage Bucket, Local Uploads Copy, or Base64 Fallback)
  Future<String> uploadProductImage(Uint8List bytes, String fileName, {String? localFilePath}) async {
    final fileExt = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
    final mimeType = fileExt == 'png' ? 'image/png' : 'image/jpeg';

    if (_client != null) {
      try {
        final uniqueName = 'prod_${DateTime.now().millisecondsSinceEpoch}_${const Uuid().v4().substring(0, 6)}.$fileExt';
        await _client!.storage.from('menu-images').uploadBinary(
          uniqueName,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: true),
        );
        final publicUrl = _client!.storage.from('menu-images').getPublicUrl(uniqueName);
        if (publicUrl.isNotEmpty) {
          return publicUrl;
        }
      } catch (e) {
        debugPrint('Supabase storage upload error: $e');
      }
    }

    // Save a local permanent copy in project uploads folder on desktop
    final savedPath = await saveUploadedImage(bytes, fileName);
    if (savedPath != null && savedPath.isNotEmpty) {
      return savedPath;
    }

    // Fallback to existing local path if provided
    if (localFilePath != null && localFilePath.isNotEmpty && fileExists(localFilePath)) {
      return localFilePath;
    }

    // Direct Data URI (stored directly in products table image text column)
    final base64String = base64Encode(bytes);
    return 'data:$mimeType;base64,$base64String';
  }

  // Cart & Table-Specific Management
  void _syncActiveCartToTable() {
    final key = selectedTable.isEmpty ? '__direct__' : selectedTable;
    tableCarts[key] = List.from(cart);
    tableCustomerNames[key] = customerName;
    tableCustomerMobiles[key] = customerMobile;
  }

  void selectTable(String tableName) {
    _syncActiveCartToTable();

    if (selectedTable == tableName) {
      // Toggle / deselect table -> back to direct quick bill!
      selectedTable = '';
      cart = List.from(tableCarts['__direct__'] ?? []);
      customerName = tableCustomerNames['__direct__'] ?? '';
      customerMobile = tableCustomerMobiles['__direct__'] ?? '';
    } else {
      selectedTable = tableName;
      cart = List.from(tableCarts[tableName] ?? []);
      customerName = tableCustomerNames[tableName] ?? '';
      customerMobile = tableCustomerMobiles[tableName] ?? '';
    }
    _saveToLocalCache();
    notifyListeners();
  }

  void deselectTable() {
    _syncActiveCartToTable();
    selectedTable = '';
    cart = List.from(tableCarts['__direct__'] ?? []);
    customerName = tableCustomerNames['__direct__'] ?? '';
    customerMobile = tableCustomerMobiles['__direct__'] ?? '';
    notifyListeners();
  }

  List<CartItem> getTableCart(String tableName) {
    if (selectedTable == tableName) return cart;
    return tableCarts[tableName] ?? [];
  }

  double getTableTotal(String tableName) {
    final items = getTableCart(tableName);
    return items.fold(0.0, (sum, i) => sum + i.totalPrice);
  }

  int getTableItemsCount(String tableName) {
    final items = getTableCart(tableName);
    return items.fold(0, (sum, i) => sum + i.qty);
  }

  bool isTableOccupied(String tableName) {
    return getTableCart(tableName).isNotEmpty;
  }

  void addToCart(Product product, {ProductVariant? variant}) {
    final effectiveProduct = variant != null
        ? product.copyWith(
            name: '${product.name} (${variant.name})',
            price: variant.price,
          )
        : product;
    final index = cart.indexWhere(
      (item) =>
          item.product.id == effectiveProduct.id &&
          item.product.name == effectiveProduct.name &&
          !item.isLoyaltyFree,
    );
    if (index >= 0) {
      cart[index].qty++;
    } else {
      cart.add(CartItem(product: effectiveProduct, qty: 1));
    }
    _syncActiveCartToTable();
    _saveToLocalCache();
    notifyListeners();
  }

  void updateCartQty(int productId, int delta, {bool isLoyaltyFree = false, String? productName}) {
    final index = cart.indexWhere(
      (item) =>
          item.product.id == productId &&
          item.isLoyaltyFree == isLoyaltyFree &&
          (productName == null || item.product.name == productName),
    );
    if (index >= 0) {
      if (isLoyaltyFree) return; // Free items cannot be quantity-adjusted
      cart[index].qty += delta;
      if (cart[index].qty <= 0) {
        cart.removeAt(index);
      }
      _syncActiveCartToTable();
      _saveToLocalCache();
      notifyListeners();
    }
  }

  void removeFromCart(int productId, {bool isLoyaltyFree = false, String? productName}) {
    cart.removeWhere(
      (item) =>
          item.product.id == productId &&
          item.isLoyaltyFree == isLoyaltyFree &&
          (productName == null || item.product.name == productName),
    );
    _syncActiveCartToTable();
    _saveToLocalCache();
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    appliedCouponCode = null;
    discountRate = settings.defaultDiscount;
    _syncActiveCartToTable();
    _saveToLocalCache();
    notifyListeners();
  }

  void setDiscountRate(double rate) {
    discountRate = rate.clamp(0.0, 100.0);
    appliedCouponCode = null;
    _saveToLocalCache();
    notifyListeners();
  }

  bool applyCoupon(String code) {
    final coupon = coupons.firstWhere(
      (c) => c.code.trim().toUpperCase() == code.trim().toUpperCase() && c.isActive,
      orElse: () => CouponModel(code: '', discount: 0),
    );

    if (coupon.code.isEmpty) return false;
    if (coupon.minOrder > 0 && subtotal < coupon.minOrder) return false;

    appliedCouponCode = coupon.code;
    discountRate = coupon.discount;
    _saveToLocalCache();
    notifyListeners();
    return true;
  }

  void removeCoupon() {
    appliedCouponCode = null;
    discountRate = settings.defaultDiscount;
    _saveToLocalCache();
    notifyListeners();
  }

  void setSelectedTable(String table) {
    selectedTable = table;
    notifyListeners();
  }

  void setOrderMode(String mode) {
    orderMode = mode;
    notifyListeners();
  }

  void setCustomerInfo(String name, String mobile) {
    customerName = name;
    customerMobile = mobile;
    _checkLoyaltyReward();
    notifyListeners();
  }

  // Customer Loyalty Detection & Reward
  String normalizeMobile(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      return digits.substring(2);
    }
    return digits;
  }

  List<OrderModel> getCustomerOrders(String mobile) {
    final key = normalizeMobile(mobile);
    if (key.isEmpty) return [];
    return orders.where((o) => normalizeMobile(o.customerMobile) == key).toList();
  }

  Product? getFavoriteCustomerProduct(String mobile) {
    final key = normalizeMobile(mobile);
    if (key.isEmpty) return null;
    final customerPastOrders = getCustomerOrders(key);
    final countMap = <String, int>{};
    for (var o in customerPastOrders) {
      for (var item in o.items) {
        if (!item.isLoyaltyFree) {
          countMap[item.product.name] = (countMap[item.product.name] ?? 0) + item.qty;
        }
      }
    }
    if (countMap.isEmpty) return null;
    final sorted = countMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final favName = sorted.first.key;
    return products.firstWhere(
      (p) => p.name.toLowerCase() == favName.toLowerCase(),
      orElse: () => products.first,
    );
  }

  Map<String, dynamic> getLoyaltyState(String mobile) {
    final key = normalizeMobile(mobile);
    final count = getCustomerOrders(key).length;
    final every = settings.loyaltyOrderThreshold;
    final earned = count ~/ every;
    int milestone = 0;

    for (int n = 1; n <= earned; n++) {
      final alreadyRedeemed = loyaltyRedemptions.any(
        (r) => normalizeMobile(r['mobile']?.toString() ?? '') == key && r['milestone'] == n,
      );
      if (!alreadyRedeemed) {
        milestone = n;
        break;
      }
    }

    final favorite = getFavoriteCustomerProduct(key);
    final remaining = every - (count % every);
    return {
      'mobile': key,
      'orderCount': count,
      'every': every,
      'milestone': milestone,
      'favoriteProduct': favorite,
      'remaining': remaining,
      'isEligible': milestone > 0 && favorite != null,
    };
  }

  void _checkLoyaltyReward() {
    final key = normalizeMobile(customerMobile);
    if (key.length == 10) {
      final existingCust = customers.firstWhere(
        (c) => normalizeMobile(c.mobile) == key,
        orElse: () => CustomerModel(name: '', mobile: ''),
      );
      if (existingCust.name.isNotEmpty && customerName.isEmpty) {
        customerName = existingCust.name;
      }
    }
  }

  bool redeemLoyaltyReward() {
    final state = getLoyaltyState(customerMobile);
    if (state['isEligible'] != true) return false;
    final Product product = state['favoriteProduct'];
    final int milestone = state['milestone'];

    if (cart.any((i) => i.isLoyaltyFree)) return false;

    cart.add(CartItem(
      product: product,
      qty: 1,
      isLoyaltyFree: true,
      loyaltyMobile: normalizeMobile(customerMobile),
      loyaltyMilestone: milestone,
    ));
    _saveToLocalCache();
    notifyListeners();
    return true;
  }

  // Save Bill / Place Order
  Future<OrderModel?> saveBill() async {
    if (cart.isEmpty) return null;

    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final orderId = 'ORD-$_nextOrderNumber';
    _nextOrderNumber++;

    CartItem? freeItem = cart.firstWhere(
      (item) => item.isLoyaltyFree,
      orElse: () => CartItem(product: Product(id: 0, name: '', category: '', price: 0)),
    );

    Map<String, dynamic>? loyaltyRewardMap;
    if (freeItem.isLoyaltyFree) {
      loyaltyRewardMap = {
        'mobile': normalizeMobile(freeItem.loyaltyMobile ?? customerMobile),
        'milestone': freeItem.loyaltyMilestone ?? 0,
        'item': freeItem.product.name,
      };
      loyaltyRedemptions.add({
        'mobile': loyaltyRewardMap['mobile'],
        'milestone': loyaltyRewardMap['milestone'],
        'order_id': orderId,
        'item': loyaltyRewardMap['item'],
      });
    }

    final newOrder = OrderModel(
      id: orderId,
      date: dateStr,
      time: timeStr,
      mode: orderMode,
      table: (orderMode == 'Dine In' && selectedTable.isNotEmpty) ? selectedTable : '—',
      customerName: customerName.trim().isEmpty ? 'Walk-in Customer' : customerName.trim(),
      customerMobile: normalizeMobile(customerMobile),
      items: List.from(cart),
      subtotal: subtotal,
      discount: discountAmount,
      cgst: cgstAmount,
      sgst: sgstAmount,
      total: grandTotalRounded.toDouble(),
      status: 'Paid',
      loyaltyReward: loyaltyRewardMap,
    );

    orders.insert(0, newOrder);
    lastSavedBill = newOrder;

    // Update Customer Profile
    if (newOrder.customerMobile.isNotEmpty) {
      final custIndex = customers.indexWhere((c) => normalizeMobile(c.mobile) == newOrder.customerMobile);
      if (custIndex >= 0) {
        customers[custIndex].name = newOrder.customerName;
        customers[custIndex].ordersCount++;
        customers[custIndex].totalSpent += newOrder.total;
        customers[custIndex].lastVisit = now;
      } else {
        customers.add(CustomerModel(
          name: newOrder.customerName,
          mobile: newOrder.customerMobile,
          ordersCount: 1,
          totalSpent: newOrder.total,
          lastVisit: now,
        ));
      }
    }

    // Save to Supabase
    _persistOrderToSupabase(newOrder);

    // Reset Table Cart if a table was used
    final usedTable = selectedTable;
    if (usedTable.isNotEmpty) {
      tableCarts.remove(usedTable);
      tableCustomerNames.remove(usedTable);
      tableCustomerMobiles.remove(usedTable);
      final tIndex = tables.indexWhere((t) => t.name == usedTable);
      if (tIndex >= 0) {
        tables[tIndex].status = 'Available';
      }
    } else {
      tableCarts.remove('__direct__');
      tableCustomerNames.remove('__direct__');
      tableCustomerMobiles.remove('__direct__');
    }

    // Mark applied coupon as used
    if (appliedCouponCode != null) {
      final cIndex = coupons.indexWhere((c) => c.code == appliedCouponCode);
      if (cIndex >= 0) {
        coupons[cIndex].isUsed = true;
        coupons[cIndex].status = 'Used';
        _persistCouponToSupabase(coupons[cIndex]);
      }
    }

    // Reset Cart & Fields
    cart.clear();
    customerName = '';
    customerMobile = '';
    appliedCouponCode = null;
    selectedTable = ''; // Reset table selection
    discountRate = settings.defaultDiscount;
    await _saveToLocalCache();
    notifyListeners();
    return newOrder;
  }

  Future<void> _persistCouponToSupabase(CouponModel coupon) async {
    if (_client == null) return;
    try {
      await _client!.from('coupons').upsert(coupon.toMap(), onConflict: 'code');
    } catch (e) {
      debugPrint('Persist coupon error: $e');
    }
  }

  List<CouponModel> getAvailableCouponsForCustomer(String mobile) {
    final cleanMobile = normalizeMobile(mobile);
    if (cleanMobile.length != 10) {
      return coupons.where((c) => c.isActive && (c.targetMobile == null || c.targetMobile!.isEmpty)).toList();
    }

    // Auto generate 10% welcome coupon for new mobile number!
    final isExisting = customers.any((c) => normalizeMobile(c.mobile) == cleanMobile);
    final hasWelcome = coupons.any((c) => c.targetMobile == cleanMobile);

    if (!isExisting && !hasWelcome) {
      final expiryDate = DateTime.now().add(const Duration(days: 30));
      final expiryStr = '${expiryDate.year}-${expiryDate.month.toString().padLeft(2, '0')}-${expiryDate.day.toString().padLeft(2, '0')}';
      final welcomeCoupon = CouponModel(
        code: 'WELCOME10-${cleanMobile.substring(6)}',
        discount: 10.0,
        minOrder: 0.0,
        status: 'Active',
        expiryDate: expiryStr,
        targetMobile: cleanMobile,
        occasion: 'Welcome 10% (Valid 30 Days)',
      );
      coupons.insert(0, welcomeCoupon);
      _persistCouponToSupabase(welcomeCoupon);
      _saveToLocalCache();
    }

    return coupons.where((c) {
      if (!c.isActive) return false;
      if (c.targetMobile != null && c.targetMobile!.isNotEmpty && c.targetMobile != cleanMobile) {
        return false;
      }
      return true;
    }).toList();
  }

  void generateFestivalCoupon({
    required String festivalName,
    required double discount,
    required double minOrder,
    required int validDays,
  }) {
    final expiryDate = DateTime.now().add(Duration(days: validDays));
    final expiryStr = '${expiryDate.year}-${expiryDate.month.toString().padLeft(2, '0')}-${expiryDate.day.toString().padLeft(2, '0')}';
    final cleanName = festivalName.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final prefix = cleanName.length > 7 ? cleanName.substring(0, 7) : cleanName;
    final code = '$prefix${discount.toInt()}';

    if (!coupons.any((c) => c.code == code)) {
      final cpn = CouponModel(
        code: code,
        discount: discount,
        minOrder: minOrder,
        status: 'Active',
        expiryDate: expiryStr,
        occasion: '$festivalName Special',
      );
      addCoupon(cpn);
    }
  }

  void recordCouponNotification(CouponModel coupon) {
    coupon.notifyCount++;
    _persistCouponToSupabase(coupon);
    _saveToLocalCache();
    notifyListeners();
  }

  Future<void> _persistOrderToSupabase(OrderModel order) async {
    if (_client == null) return;
    try {
      await _client!.from('orders').upsert(order.toMap());

      if (order.customerMobile.isNotEmpty) {
        final cust = customers.firstWhere((c) => normalizeMobile(c.mobile) == order.customerMobile);
        await _client!.from('customers').upsert({
          'mobile': cust.mobile,
          'name': cust.name,
          'orders_count': cust.ordersCount,
          'total_spent': cust.totalSpent,
          'last_visit': DateTime.now().toIso8601String(),
        }, onConflict: 'mobile');
      }

      if (order.loyaltyReward != null) {
        await _client!.from('loyalty_redemptions').insert({
          'mobile': order.loyaltyReward!['mobile'],
          'milestone': order.loyaltyReward!['milestone'],
          'order_id': order.id,
          'item': order.loyaltyReward!['item'],
        });
      }
    } catch (e) {
      debugPrint('Persist order to Supabase failed: $e');
    }
  }

  // Delete Order
  Future<void> deleteOrder(String orderId) async {
    orders.removeWhere((o) => o.id == orderId);
    if (_client != null) {
      try {
        await _client!.from('orders').delete().eq('id', orderId);
      } catch (e) {
        debugPrint('Delete order from Supabase failed: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  // Update Order (Bill Correction)
  Future<void> updateOrder(OrderModel updatedOrder) async {
    final index = orders.indexWhere((o) => o.id == updatedOrder.id);
    if (index >= 0) {
      orders[index] = updatedOrder;
      if (_client != null) {
        try {
          await _client!.from('orders').upsert(updatedOrder.toMap());
        } catch (e) {
          debugPrint('Update order error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
  }

  int? _resolveCategoryId(String categoryName) {
    final clean = categoryName.trim().toLowerCase();
    if (clean.isEmpty) return null;
    for (final c in categories) {
      if (c.name.trim().toLowerCase() == clean && c.id != null) {
        return c.id;
      }
    }
    return null;
  }

  ItemCategory? _resolveCategoryById(int? categoryId) {
    if (categoryId == null) return null;
    for (final c in categories) {
      if (c.id == categoryId) return c;
    }
    return null;
  }

  Product _hydrateProductFromMenuItemsRow(Map<String, dynamic> row) {
    final parsed = Product.fromMap(row);
    final catMeta = _resolveCategoryById(parsed.categoryId);
    final resolvedCategory = parsed.category.trim().isNotEmpty
        ? parsed.category.trim()
        : (catMeta?.name ?? '');
    final resolvedEmoji = (parsed.emoji.isNotEmpty && parsed.emoji != '🍽️')
        ? parsed.emoji
        : ((catMeta != null && catMeta.icon.isNotEmpty) ? catMeta.icon : '🍽️');

    return parsed.copyWith(
      category: resolvedCategory,
      emoji: resolvedEmoji,
    );
  }

  Future<int?> _ensureCategoryIdInSupabase(String categoryName, {String fallbackIcon = '🍽️'}) async {
    final existingId = _resolveCategoryId(categoryName);
    if (existingId != null) return existingId;
    if (_client == null || categoryName.trim().isEmpty) return null;
    try {
      final cleanName = categoryName.trim();
      final existing = await _client!
          .from('categories')
          .select()
          .ilike('name', cleanName)
          .maybeSingle();
      if (existing != null) {
        final cat = ItemCategory.fromMap(existing);
        final idx = categories.indexWhere((c) => c.name.trim().toLowerCase() == cleanName.toLowerCase());
        if (idx >= 0) {
          categories[idx] = cat;
        } else {
          categories.add(cat);
        }
        return cat.id;
      }
      final inserted = await _client!
          .from('categories')
          .insert({
            'name': cleanName,
            'icon': fallbackIcon.isNotEmpty ? fallbackIcon : '🍽️',
            'display_order': categories.length,
          })
          .select()
          .single();
      final cat = ItemCategory.fromMap(inserted);
      final idx = categories.indexWhere((c) => c.name.trim().toLowerCase() == cleanName.toLowerCase());
      if (idx >= 0) {
        categories[idx] = cat;
      } else {
        categories.add(cat);
      }
      return cat.id;
    } catch (e) {
      debugPrint('Ensure category_id error for $categoryName: $e');
      return null;
    }
  }

  @visibleForTesting
  Map<String, dynamic> buildMenuItemPayload(
    Product product, {
    int? resolvedCategoryId,
    bool includeVariantsColumn = false,
  }) {
    final catId = resolvedCategoryId ?? product.categoryId ?? _resolveCategoryId(product.category);
    final baseDesc = (product.description != null && product.description!.isNotEmpty)
        ? product.description!
        : '';
    return <String, dynamic>{
      if (product.id > 0) 'id': product.id,
      'name': product.name,
      if (catId != null) 'category_id': catId,
      'price': product.price,
      'image_url': product.image,
      'is_quick': product.isQuick,
      'tag': product.tag,
      'description': Product.encodeDescriptionWithVariants(
        baseDesc.isNotEmpty ? baseDesc : (product.tag.isNotEmpty ? product.tag : ''),
        product.variants,
      ),
      if (includeVariantsColumn) 'variants': product.variants.map((v) => v.toMap()).toList(),
    };
  }

  Future<Product> _upsertMenuItemRow(Product product, {bool isNew = false}) async {
    if (_client == null) return product;
    final catId = product.categoryId ??
        await _ensureCategoryIdInSupabase(product.category, fallbackIcon: product.emoji);

    var targetProduct = product;
    if (isNew) {
      try {
        final maxRow = await _client!
            .from('menu_items')
            .select('id')
            .order('id', ascending: false)
            .limit(1)
            .maybeSingle();
        final remoteMaxId = maxRow != null ? ((maxRow['id'] as num?)?.toInt() ?? 0) : 0;
        final localMaxId = products.isEmpty
            ? 0
            : products.map((p) => p.id).reduce((a, b) => a > b ? a : b);
        final safeId = (remoteMaxId > localMaxId ? remoteMaxId : localMaxId) + 1;
        if (targetProduct.id <= remoteMaxId || targetProduct.id <= 0) {
          targetProduct = targetProduct.copyWith(id: safeId);
        }
      } catch (_) {}
    }

    Map<String, dynamic> saved;
    try {
      final fullPayload = buildMenuItemPayload(
        targetProduct,
        resolvedCategoryId: catId,
        includeVariantsColumn: true,
      );
      saved = await _client!
          .from('menu_items')
          .upsert(fullPayload, onConflict: 'id')
          .select()
          .single();
    } catch (_) {
      final basePayload = buildMenuItemPayload(
        targetProduct,
        resolvedCategoryId: catId,
        includeVariantsColumn: false,
      );
      saved = await _client!
          .from('menu_items')
          .upsert(basePayload, onConflict: 'id')
          .select()
          .single();
    }
    final hydrated = _hydrateProductFromMenuItemsRow(saved);
    if (hydrated.variants.isEmpty && targetProduct.variants.isNotEmpty) {
      return hydrated.copyWith(variants: targetProduct.variants);
    }
    return hydrated;
  }

  // Menu Items CRUD (Add, Edit, Delete) - Strictly saved to Supabase menu_items table
  Future<String?> addProduct(Product product) async {
    final catId = product.categoryId ?? _resolveCategoryId(product.category);
    var hydrated = catId != null && product.categoryId == null
        ? product.copyWith(categoryId: catId)
        : product;
    final existingIdx = products.indexWhere((p) => p.id == hydrated.id || p.name.trim().toLowerCase() == hydrated.name.trim().toLowerCase());
    if (existingIdx >= 0) {
      products[existingIdx] = hydrated;
    } else {
      products.add(hydrated);
    }

    String? saveError;
    if (_client != null) {
      try {
        final saved = await _upsertMenuItemRow(hydrated, isNew: existingIdx < 0);
        final idx = products.indexWhere((p) => p.id == hydrated.id || p.name.trim().toLowerCase() == saved.name.trim().toLowerCase());
        if (idx >= 0) {
          products[idx] = saved;
        }
      } catch (e) {
        saveError = e.toString();
        debugPrint('Add to menu_items error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
    return saveError;
  }

  Future<String?> updateProduct(Product product) async {
    final catId = product.categoryId ?? _resolveCategoryId(product.category);
    final hydrated = catId != null && product.categoryId == null
        ? product.copyWith(categoryId: catId)
        : product;
    final index = products.indexWhere((p) => p.id == hydrated.id);
    String? saveError;
    if (index >= 0) {
      products[index] = hydrated;
      // Update in cart as well if currently present
      for (var item in cart) {
        if (item.product.id == hydrated.id) {
          item.product = hydrated;
        }
      }
      if (_client != null) {
        try {
          final saved = await _upsertMenuItemRow(hydrated);
          products[index] = saved;
          for (var item in cart) {
            if (item.product.id == saved.id) {
              item.product = saved;
            }
          }
        } catch (e) {
          saveError = e.toString();
          debugPrint('Update menu_items error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
    return saveError;
  }

  Future<void> deleteProduct(int productId) async {
    products.removeWhere((p) => p.id == productId);
    cart.removeWhere((item) => item.product.id == productId);
    if (_client != null) {
      try {
        await _client!.from('menu_items').delete().eq('id', productId);
      } catch (e) {
        debugPrint('Delete menu_items error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  // Table Management
  Future<void> addTable(String name, {int seats = 4}) async {
    final newTable = RestaurantTable(name: name, seats: seats);
    tables.add(newTable);
    if (_client != null) {
      try {
        await _client!.from('restaurant_tables').upsert(newTable.toMap());
      } catch (e) {
        debugPrint('Add table error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> updateTableStatus(int index, String status) async {
    if (index >= 0 && index < tables.length) {
      tables[index].status = status;
      if (_client != null) {
        try {
          await _client!.from('restaurant_tables').upsert(tables[index].toMap(), onConflict: 'name');
        } catch (e) {
          debugPrint('Update table error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
  }

  Future<void> deleteTable(int index) async {
    if (index >= 0 && index < tables.length) {
      final name = tables[index].name;
      tables.removeAt(index);
      if (_client != null) {
        try {
          await _client!.from('restaurant_tables').delete().eq('name', name);
        } catch (e) {
          debugPrint('Delete table error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
  }

  // Inventory Management
  Future<void> _upsertInventoryInSupabase(
    InventoryItem item, {
    int? existingId,
  }) async {
    if (_client == null) return;
    final fullPayload = item.toMap();
    final basePayload = item.toBaseSupabaseMap();
    Map<String, dynamic> saved;
    try {
      if (existingId != null) {
        saved = await _client!
            .from('inventory')
            .update(fullPayload)
            .eq('id', existingId)
            .select()
            .single();
      } else {
        saved = await _client!
            .from('inventory')
            .upsert(fullPayload, onConflict: 'name')
            .select()
            .single();
      }
    } catch (_) {
      if (existingId != null) {
        saved = await _client!
            .from('inventory')
            .update(basePayload)
            .eq('id', existingId)
            .select()
            .single();
      } else {
        saved = await _client!
            .from('inventory')
            .upsert(basePayload, onConflict: 'name')
            .select()
            .single();
      }
    }
    final synced = InventoryItem.fromMap(saved);
    if (synced.image.isEmpty && item.image.isNotEmpty) {
      synced.image = item.image;
    }
    final idx = inventory.indexWhere(
      (i) =>
          (existingId != null && i.id == existingId) ||
          i.name.trim().toLowerCase() == item.name.trim().toLowerCase(),
    );
    if (idx >= 0) {
      inventory[idx] = synced;
    }
  }

  Future<String?> addOrUpdateInventory(InventoryItem item) async {
    final index = inventory.indexWhere(
      (i) => (item.id != null && i.id == item.id) || i.name.trim().toLowerCase() == item.name.trim().toLowerCase(),
    );
    String? saveError;
    if (index >= 0) {
      final existingId = item.id ?? inventory[index].id;
      inventory[index].name = item.name.trim();
      inventory[index].qty = item.qty;
      inventory[index].unit = item.unit.trim();
      inventory[index].reorderLevel = item.reorderLevel;
      if (item.image.trim().isNotEmpty) {
        inventory[index].image = item.image.trim();
      }
      if (_client != null) {
        try {
          await _upsertInventoryInSupabase(inventory[index], existingId: existingId);
        } catch (e) {
          saveError = e.toString();
          debugPrint('Update inventory error: $e');
        }
      }
    } else {
      inventory.add(item);
      if (_client != null) {
        try {
          await _upsertInventoryInSupabase(item);
        } catch (e) {
          saveError = e.toString();
          debugPrint('Insert inventory error: $e');
        }
      }
    }
    await _saveToLocalCache();
    notifyListeners();
    return saveError;
  }

  Future<String?> recordInventoryUsage(InventoryUsageLog log) async {
    inventoryUsageLogs.insert(0, log);
    String? saveError;
    if (_client != null) {
      try {
        await _client!.from('inventory_usage_logs').upsert(log.toMap());
      } catch (e) {
        saveError = e.toString();
        debugPrint('Record inventory usage error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
    return saveError;
  }

  Future<String?> deleteInventory(int index) async {
    String? deleteError;
    if (index >= 0 && index < inventory.length) {
      final target = inventory[index];
      inventory.removeAt(index);
      if (_client != null) {
        try {
          if (target.id != null) {
            await _client!.from('inventory').delete().eq('id', target.id!);
          } else {
            await _client!.from('inventory').delete().eq('name', target.name);
          }
        } catch (e) {
          deleteError = e.toString();
          debugPrint('Delete inventory error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
    return deleteError;
  }

  // Purchases Management
  Future<String?> recordPurchase(PurchaseItem item) async {
    purchases.insert(0, item);
    final invIndex = inventory.indexWhere((i) => i.name.trim().toLowerCase() == item.item.trim().toLowerCase());
    late InventoryItem targetInv;
    if (invIndex >= 0) {
      inventory[invIndex].qty += item.qty;
      if (item.unit.trim().isNotEmpty) {
        inventory[invIndex].unit = item.unit.trim();
      }
      if (item.image.trim().isNotEmpty) {
        inventory[invIndex].image = item.image.trim();
      }
      targetInv = inventory[invIndex];
    } else {
      targetInv = InventoryItem(
        name: item.item.trim(),
        qty: item.qty,
        unit: item.unit.trim().isNotEmpty ? item.unit.trim() : 'kg',
        image: item.image.trim(),
      );
      inventory.add(targetInv);
    }

    String? saveError;
    if (_client != null) {
      try {
        try {
          await _client!.from('purchases').upsert(item.toMap());
        } catch (_) {
          await _client!.from('purchases').upsert(item.toBaseSupabaseMap());
        }
        await _upsertInventoryInSupabase(targetInv, existingId: targetInv.id);
      } catch (e) {
        saveError = e.toString();
        debugPrint('Record purchase error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
    return saveError;
  }

  Future<String?> deletePurchase(String purchaseId) async {
    String? deleteError;
    purchases.removeWhere((p) => p.id == purchaseId);
    if (_client != null) {
      try {
        await _client!.from('purchases').delete().eq('id', purchaseId);
      } catch (e) {
        deleteError = e.toString();
        debugPrint('Delete purchase error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
    return deleteError;
  }

  // Expenses Management
  Future<void> recordExpense(ExpenseItem item) async {
    expenses.insert(0, item);
    if (_client != null) {
      try {
        await _client!.from('expenses').upsert(item.toMap());
      } catch (e) {
        debugPrint('Record expense error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> deleteExpense(String expenseId) async {
    expenses.removeWhere((e) => e.id == expenseId);
    if (_client != null) {
      try {
        await _client!.from('expenses').delete().eq('id', expenseId);
      } catch (e) {
        debugPrint('Delete expense error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  // Staff Management
  Future<String?> addOrUpdateStaff(StaffMember member, {bool registerAuth = false}) async {
    lastAuthNotice = '';
    lastAuthSucceeded = true;
    final index = staff.indexWhere(
      (s) => (member.id != null && s.id == member.id) || s.name.trim().toLowerCase() == member.name.trim().toLowerCase(),
    );
    if (index >= 0) {
      staff[index] = member;
    } else {
      staff.add(member);
    }

    String? dbError;
    if (_client != null) {
      try {
        Map<String, dynamic>? savedRow;
        try {
          if (member.id != null) {
            savedRow = await _client!
                .from('staff')
                .update(member.toMap()..remove('id'))
                .eq('id', member.id!)
                .select()
                .single();
          } else {
            savedRow = await _client!
                .from('staff')
                .upsert(member.toMap()..remove('id'), onConflict: 'name')
                .select()
                .single();
          }
        } catch (e) {
          debugPrint('Staff full save fallback ($e), saving base columns...');
          if (member.id != null) {
            savedRow = await _client!
                .from('staff')
                .update(member.toBasicSupabaseMap())
                .eq('id', member.id!)
                .select()
                .single();
          } else {
            final existing = await _client!
                .from('staff')
                .select('id')
                .eq('name', member.name)
                .maybeSingle();
            if (existing != null) {
              savedRow = await _client!
                  .from('staff')
                  .update(member.toBasicSupabaseMap())
                  .eq('id', existing['id'])
                  .select()
                  .single();
            } else {
              savedRow = await _client!
                  .from('staff')
                  .insert(member.toBasicSupabaseMap())
                  .select()
                  .single();
            }
          }
        }

        final savedId = savedRow['id'] is num ? (savedRow['id'] as num).toInt() : null;
        if (savedId != null && member.id == null) {
          final idx = staff.indexWhere((s) => s.name.trim().toLowerCase() == member.name.trim().toLowerCase());
          if (idx >= 0) {
            staff[idx] = StaffMember(
              id: savedId,
              name: member.name,
              email: member.effectiveEmail,
              phone: member.phone,
              role: member.role,
              status: member.status,
              shift: member.shift,
              salary: member.salary,
              loginId: member.loginId,
              password: member.password,
              hasRealEmail: member.hasRealEmail,
              permissions: member.permissions,
            );
          }
        }
      } catch (e) {
        dbError = e.toString();
        debugPrint('Save staff error: $e');
      }
    }

    if (registerAuth) {
      final authRes = await _registerUserInSupabaseAuth(member);
      lastAuthSucceeded = authRes.ok;
      lastAuthNotice = authRes.message;
    }

    await _saveToLocalCache();
    notifyListeners();
    return dbError;
  }

  Future<void> deleteStaff(int index) async {
    if (index >= 0 && index < staff.length) {
      final name = staff[index].name;
      staff.removeAt(index);
      if (_client != null) {
        try {
          await _client!.from('staff').delete().eq('name', name);
        } catch (e) {
          debugPrint('Delete staff error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
  }

  String staffRecordKey(StaffMember member) =>
      member.id != null ? 'id:${member.id}' : member.name.trim().toLowerCase();

  bool _matchesStaffRecord(StaffMember member, String key, String name) {
    final mKey = staffRecordKey(member);
    if (key.isNotEmpty && (key == mKey || key == member.name.trim().toLowerCase())) {
      return true;
    }
    return name.trim().isNotEmpty &&
        name.trim().toLowerCase() == member.name.trim().toLowerCase();
  }

  List<StaffShiftEntry> shiftsForStaff(StaffMember member) =>
      staffShiftLogs.where((s) => _matchesStaffRecord(member, s.staffKey, s.staffName)).toList();

  List<StaffAttendanceEntry> attendanceForStaff(StaffMember member) =>
      staffAttendanceLogs.where((a) => _matchesStaffRecord(member, a.staffKey, a.staffName)).toList();

  List<StaffPayoutEntry> payoutsForStaff(StaffMember member) =>
      staffPayoutLogs.where((p) => _matchesStaffRecord(member, p.staffKey, p.staffName)).toList();

  List<StaffLeaveEntry> leavesForStaff(StaffMember member) =>
      staffLeaveLogs.where((l) => _matchesStaffRecord(member, l.staffKey, l.staffName)).toList();

  Future<void> recordStaffShift(StaffShiftEntry entry) async {
    staffShiftLogs.insert(0, entry);
    if (_client != null) {
      try {
        await _client!.from('staff_shifts').upsert(entry.toMap());
      } catch (e) {
        debugPrint('Record staff shift error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> deleteStaffShift(String shiftId) async {
    staffShiftLogs.removeWhere((s) => s.id == shiftId);
    if (_client != null) {
      try {
        await _client!.from('staff_shifts').delete().eq('id', shiftId);
      } catch (e) {
        debugPrint('Delete staff shift error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> recordStaffAttendance(
    StaffAttendanceEntry entry, {
    StaffMember? staffMember,
  }) async {
    staffAttendanceLogs.insert(0, entry);
    if (staffMember != null) {
      staffMember.status = entry.status == 'Half Day' ? 'Present' : entry.status;
      await addOrUpdateStaff(staffMember);
    }
    if (_client != null) {
      try {
        await _client!.from('staff_attendance').upsert(entry.toMap());
      } catch (e) {
        debugPrint('Record staff attendance error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> recordStaffPayout(StaffPayoutEntry entry) async {
    staffPayoutLogs.insert(0, entry);
    if (_client != null) {
      try {
        await _client!.from('staff_payouts').upsert(entry.toMap());
      } catch (e) {
        debugPrint('Record staff payout error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> recordStaffLeave(StaffLeaveEntry entry) async {
    staffLeaveLogs.insert(0, entry);
    if (_client != null) {
      try {
        await _client!.from('staff_leaves').upsert(entry.toMap());
      } catch (e) {
        debugPrint('Record staff leave error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> updateStaffLeaveStatus(String leaveId, String newStatus) async {
    final idx = staffLeaveLogs.indexWhere((l) => l.id == leaveId);
    if (idx < 0) return;
    final old = staffLeaveLogs[idx];
    final updated = StaffLeaveEntry(
      id: old.id,
      staffKey: old.staffKey,
      staffName: old.staffName,
      fromDate: old.fromDate,
      toDate: old.toDate,
      leaveType: old.leaveType,
      status: newStatus,
      reason: old.reason,
    );
    staffLeaveLogs[idx] = updated;
    if (_client != null) {
      try {
        await _client!.from('staff_leaves').upsert(updated.toMap());
      } catch (e) {
        debugPrint('Update staff leave error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  // Coupons Management
  Future<void> addCoupon(CouponModel coupon) async {
    coupons.add(coupon);
    if (_client != null) {
      try {
        await _client!.from('coupons').upsert(coupon.toMap(), onConflict: 'code');
      } catch (e) {
        debugPrint('Add coupon error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  // Customer Management
  Future<void> saveOrUpdateCustomer(CustomerModel cust) async {
    final index = customers.indexWhere((c) => normalizeMobile(c.mobile) == normalizeMobile(cust.mobile));
    if (index >= 0) {
      customers[index] = cust;
    } else {
      customers.add(cust);
    }
    await _saveToLocalCache();
    notifyListeners();
    if (_client != null) {
      try {
        await _client!.from('customers').upsert(cust.toMap(), onConflict: 'mobile');
      } catch (e) {
        debugPrint('Save customer error: $e');
      }
    }
  }

  Future<void> toggleCouponStatus(int index) async {
    if (index >= 0 && index < coupons.length) {
      coupons[index].status = coupons[index].status == 'Active' ? 'Inactive' : 'Active';
      if (_client != null) {
        try {
          await _client!.from('coupons').upsert(coupons[index].toMap(), onConflict: 'code');
        } catch (e) {
          debugPrint('Toggle coupon error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
  }

  Future<void> deleteCoupon(int index) async {
    if (index >= 0 && index < coupons.length) {
      final code = coupons[index].code;
      coupons.removeAt(index);
      if (_client != null) {
        try {
          await _client!.from('coupons').delete().eq('code', code);
        } catch (e) {
          debugPrint('Delete coupon error: $e');
        }
      }
      await _saveToLocalCache();
      notifyListeners();
    }
  }

  // Settings Management - Immediately saved & reflected across the entire app
  Future<void> saveSettings(AppSettings newSettings) async {
    final bool urlOrKeyChanged =
        newSettings.supabaseUrl != settings.supabaseUrl || newSettings.supabaseAnonKey != settings.supabaseAnonKey;
    final int oldTableCount = settings.tableCount;

    settings = newSettings;
    if (appliedCouponCode == null) {
      discountRate = settings.defaultDiscount;
    }
    orderMode = settings.defaultOrderMode;

    // Dynamically adjust tables if tableCount changed
    if (newSettings.tableCount != oldTableCount && newSettings.tableCount > 0) {
      if (tables.length < newSettings.tableCount) {
        for (int i = tables.length + 1; i <= newSettings.tableCount; i++) {
          final newTbl = RestaurantTable(name: 'T$i', seats: 4);
          tables.add(newTbl);
          if (_client != null && tablesExist) {
            try {
              await _client!.from('restaurant_tables').upsert(newTbl.toMap(), onConflict: 'name');
            } catch (_) {}
          }
        }
      }
    }

    if (_client != null && tablesExist) {
      try {
        await _client!.from('settings').upsert(newSettings.toMap(), onConflict: 'id');
      } catch (e) {
        debugPrint('Save settings error: $e');
      }
    }
    await _saveToLocalCache();

    if (urlOrKeyChanged) {
      await reconnectSupabase(newUrl: newSettings.supabaseUrl, newKey: newSettings.supabaseAnonKey);
    }

    notifyListeners();
  }

  // Reconnect / Change Supabase Credentials on the fly
  Future<String> reconnectSupabase({String? newUrl, String? newKey}) async {
    if (newUrl != null && newUrl.trim().isNotEmpty) {
      settings.supabaseUrl = newUrl.trim();
    }
    if (newKey != null && newKey.trim().isNotEmpty) {
      settings.supabaseAnonKey = newKey.trim();
    }
    await _saveToLocalCache();

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      _isConnected = true;
      await syncAllFromSupabase();
      _setupRealtimeSubscription();
      notifyListeners();
      return 'Connected to Supabase successfully!';
    } catch (e) {
      _isConnected = false;
      _statusMessage = 'Connection failed: $e';
      notifyListeners();
      return 'Connection error: $e';
    }
  }

  // Categories CRUD
  Future<void> addCategory(ItemCategory category) async {
    final catName = category.name.trim();
    if (catName.isEmpty) return;
    
    final existsInMem = categories.any((c) => c.name.toLowerCase() == catName.toLowerCase());
    if (!existsInMem) {
      categories.add(category);
    }
    if (_client != null) {
      try {
        final catMap = {
          'name': catName,
          'icon': category.icon,
          'display_order': category.displayOrder,
        };
        final existing = await _client!.from('categories').select().eq('name', catName).maybeSingle();
        if (existing == null) {
          final inserted = await _client!.from('categories').insert(catMap).select().single();
          final savedCat = ItemCategory.fromMap(inserted);
          final idx = categories.indexWhere((c) => c.name.toLowerCase() == catName.toLowerCase());
          if (idx >= 0) categories[idx] = savedCat;
        } else {
          final updated = await _client!.from('categories').update(catMap).eq('name', catName).select().single();
          final savedCat = ItemCategory.fromMap(updated);
          final idx = categories.indexWhere((c) => c.name.toLowerCase() == catName.toLowerCase());
          if (idx >= 0) categories[idx] = savedCat;
        }
      } catch (e) {
        debugPrint('Add category error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  Future<void> deleteCategory(String name) async {
    if (name == 'All') return;
    categories.removeWhere((c) => c.name == name);
    if (_client != null && tablesExist) {
      try {
        await _client!.from('categories').delete().eq('name', name);
      } catch (e) {
        debugPrint('Delete category error: $e');
      }
    }
    await _saveToLocalCache();
    notifyListeners();
  }

  // Reset Everything to Factory Defaults
  Future<void> resetToFactoryDefaults() async {
    settings = AppSettings();
    categories = DefaultData.getCategories();
    products = DefaultData.getProducts();
    tables = DefaultData.getTables();
    inventory = DefaultData.getInventory();
    staff = DefaultData.getStaff();
    coupons = DefaultData.getCoupons();
    orders.clear();
    cart.clear();
    purchases.clear();
    expenses.clear();
    customers.clear();
    loyaltyRedemptions.clear();
    discountRate = settings.defaultDiscount;
    orderMode = settings.defaultOrderMode;
    appliedCouponCode = null;
    _nextOrderNumber = 4822;

    await _saveToLocalCache();
    notifyListeners();
  }

  // Reset All POS Data & Clear Supabase for a Brand New POS
  Future<void> resetAllDataForNewPos() async {
    orders.clear();
    cart.clear();
    purchases.clear();
    expenses.clear();
    customers.clear();
    loyaltyRedemptions.clear();
    tableCarts.clear();
    tableCustomerNames.clear();
    tableCustomerMobiles.clear();
    selectedTable = '';
    customerName = '';
    customerMobile = '';
    appliedCouponCode = null;
    lastSavedBill = null;
    _nextOrderNumber = 1001;

    // Reset table statuses to Available
    for (var t in tables) {
      t.status = 'Available';
    }

    // Preserve existing Admin accounts only (no hardcoded credentials)
    staff = staff.where((s) => s.isAdmin).toList();
    currentStaff = staff.isNotEmpty ? staff.first : null;

    await _saveToLocalCache();
    notifyListeners();

    // Clear Supabase Database Tables if connected
    if (_client != null) {
      try {
        await _client!.from('order_items').delete().neq('id', -999999);
      } catch (e) {
        debugPrint('Clear Supabase order_items: $e');
      }
      try {
        await _client!.from('orders').delete().neq('id', '___CLEAR_ALL___');
      } catch (e) {
        debugPrint('Clear Supabase orders: $e');
      }
      try {
        await _client!.from('customers').delete().neq('mobile', '___CLEAR_ALL___');
      } catch (e) {
        debugPrint('Clear Supabase customers: $e');
      }
      try {
        await _client!.from('purchases').delete().neq('id', '___CLEAR_ALL___');
      } catch (e) {
        debugPrint('Clear Supabase purchases: $e');
      }
      try {
        await _client!.from('expenses').delete().neq('id', '___CLEAR_ALL___');
      } catch (e) {
        debugPrint('Clear Supabase expenses: $e');
      }
      try {
        await _client!.from('loyalty_redemptions').delete().neq('id', -999999);
      } catch (e) {
        debugPrint('Clear Supabase loyalty_redemptions: $e');
      }
      try {
        for (var t in tables) {
          await _client!.from('restaurant_tables').upsert(t.toMap(), onConflict: 'name');
        }
      } catch (e) {
        debugPrint('Reset Supabase tables: $e');
      }
      try {
        await _client!.from('staff').delete().neq('name', '___CLEAR_ALL___');
        await _client!.from('staff').upsert(staff.first.toMap(), onConflict: 'name');
      } catch (e) {
        debugPrint('Sync clean admin staff: $e');
      }
    }
  }

  // Restore POS State from JSON string
  Future<String> restoreFromJson(String jsonStr) async {
    try {
      final data = jsonDecode(jsonStr);
      if (data['settings'] != null) settings = AppSettings.fromMap(data['settings']);
      if (data['products'] != null) {
        products = (data['products'] as List).map((p) => Product.fromMap(p)).toList();
      }
      if (data['categories'] != null) {
        categories = (data['categories'] as List).map((c) => ItemCategory.fromMap(c)).toList();
      }
      if (data['tables'] != null) {
        tables = (data['tables'] as List).map((t) => RestaurantTable.fromMap(t)).toList();
      }
      if (data['orders'] != null) {
        orders = (data['orders'] as List).map((o) => OrderModel.fromMap(o)).toList();
      }
      if (data['inventory'] != null) {
        inventory = (data['inventory'] as List).map((i) => InventoryItem.fromMap(i)).toList();
      }
      if (data['purchases'] != null) {
        purchases = (data['purchases'] as List).map((p) => PurchaseItem.fromMap(p)).toList();
      }
      if (data['expenses'] != null) {
        expenses = (data['expenses'] as List).map((e) => ExpenseItem.fromMap(e)).toList();
      }
      if (data['customers'] != null) {
        customers = (data['customers'] as List).map((c) => CustomerModel.fromMap(c)).toList();
      }
      if (data['staff'] != null) {
        staff = (data['staff'] as List).map((s) => StaffMember.fromMap(s)).toList();
      }
      if (data['coupons'] != null) {
        coupons = (data['coupons'] as List).map((c) => CouponModel.fromMap(c)).toList();
      }
      await _saveToLocalCache();
      notifyListeners();
      return 'POS Data restored successfully!';
    } catch (e) {
      return 'Restore failed: Invalid JSON format ($e)';
    }
  }

  // Database Seed to Supabase (Upload all 93 default products, categories, tables)
  Future<String> seedDefaultDataToSupabase() async {
    if (_client == null) return 'Supabase client not initialized';
    try {
      // 1. Settings
      await _client!.from('settings').upsert(settings.toMap(), onConflict: 'id');

      // 2. Categories
      final cats = DefaultData.getCategories();
      for (var c in cats) {
        try {
          final catMap = {
            'name': c.name,
            'icon': c.icon,
            'display_order': c.displayOrder,
          };
          final existing = await _client!.from('categories').select('id').eq('name', c.name).maybeSingle();
          if (existing == null) {
            await _client!.from('categories').insert(catMap);
          } else {
            await _client!.from('categories').update(catMap).eq('name', c.name);
          }
        } catch (e) {
          debugPrint('Seed category ${c.name} error: $e');
        }
      }

      // 3. Menu Items (all 93 items) -> saved to menu_items table
      final prods = DefaultData.getProducts();
      for (var p in prods) {
        try {
          await _upsertMenuItemRow(p);
        } catch (e) {
          debugPrint('Seed menu_items ${p.name} error: $e');
        }
      }

      // 4. Tables
      final tbls = DefaultData.getTables().map((t) => t.toMap()).toList();
      for (var t in tbls) {
        try {
          await _client!.from('restaurant_tables').upsert(t, onConflict: 'name');
        } catch (_) {}
      }

      // 5. Inventory
      final invs = DefaultData.getInventory().map((i) => i.toMap()).toList();
      for (var i in invs) {
        try {
          await _client!.from('inventory').upsert(i, onConflict: 'name');
        } catch (_) {}
      }

      // 6. Staff
      final stf = DefaultData.getStaff().map((s) => s.toMap()).toList();
      for (var s in stf) {
        try {
          await _client!.from('staff').upsert(s, onConflict: 'name');
        } catch (_) {}
      }

      // 7. Coupons
      final cpns = DefaultData.getCoupons().map((c) => c.toMap()).toList();
      for (var c in cpns) {
        try {
          await _client!.from('coupons').upsert(c, onConflict: 'code');
        } catch (_) {}
      }

      await syncAllFromSupabase();
      return 'Successfully seeded 93 menu dishes, categories, tables, and settings to Supabase!';
    } catch (e) {
      return 'Seeding error: ${e.toString()}';
    }
  }

  /// Explicitly syncs all categories and dishes in memory to Supabase
  Future<Map<String, int>> syncLocalMenuToSupabase() async {
    int catCount = 0;
    int prodCount = 0;

    if (_client == null) {
      return {'categories': 0, 'products': 0};
    }

    // 1. Sync Categories
    for (int i = 0; i < categories.length; i++) {
      final cat = categories[i];
      try {
        final catMap = {
          'name': cat.name,
          'icon': cat.icon,
          'display_order': cat.displayOrder,
        };
        final existing = await _client!.from('categories').select('id').eq('name', cat.name).maybeSingle();
        if (existing == null) {
          final inserted = await _client!.from('categories').insert(catMap).select().single();
          categories[i] = ItemCategory.fromMap(inserted);
        } else {
          final updated = await _client!.from('categories').update(catMap).eq('name', cat.name).select().single();
          categories[i] = ItemCategory.fromMap(updated);
        }
        catCount++;
      } catch (e) {
        debugPrint('Sync category ${cat.name} error: $e');
      }
    }

    // 2. Sync Menu Items to menu_items table
    for (var prod in products) {
      try {
        await _upsertMenuItemRow(prod);
        prodCount++;
      } catch (e) {
        debugPrint('Sync menu_items ${prod.name} error: $e');
      }
    }

    _statusMessage = 'Connected to Supabase ($prodCount items synced)';
    await _saveToLocalCache();
    notifyListeners();

    return {'categories': catCount, 'products': prodCount};
  }

  Future<void> _seedDefaultCategories() async {
    if (_client == null) return;
    try {
      final defaultCats = DefaultData.getCategories();
      for (var cat in defaultCats) {
        try {
          final catMap = {
            'name': cat.name,
            'icon': cat.icon,
            'display_order': cat.displayOrder,
          };
          final existing = await _client!.from('categories').select('id').eq('name', cat.name).maybeSingle();
          if (existing == null) {
            await _client!.from('categories').insert(catMap);
          } else {
            await _client!.from('categories').update(catMap).eq('name', cat.name);
          }
        } catch (e) {
          debugPrint('Error seeding category ${cat.name}: $e');
        }
      }
      final res = await _client!.from('categories').select().order('display_order');
      if (res.isNotEmpty) {
        categories = (res as List).map((c) => ItemCategory.fromMap(c)).toList();
      }
    } catch (e) {
      debugPrint('_seedDefaultCategories error: $e');
    }
  }

  // Local Cache
  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'settings': settings.toMap(),
        'orders': orders.map((o) => o.toMap()).toList(),
        'cart': cart.map((c) => c.toMap()).toList(),
        'categories': categories.map((c) => c.toMap()).toList(),
        'products': products.map((p) => p.toMap()).toList(),
        'tables': tables.map((t) => t.toMap()).toList(),
        'inventory': inventory.map((i) => i.toMap()).toList(),
        'inventoryUsageLogs': inventoryUsageLogs.map((u) => u.toMap()).toList(),
        'purchases': purchases.map((p) => p.toMap()).toList(),
        'expenses': expenses.map((e) => e.toMap()).toList(),
        'customers': customers.map((c) => c.toMap()).toList(),
        'staff': staff.map((s) => s.toMap()).toList(),
        'staffLoginAlerts': staffLoginAlerts.map((a) => a.toMap()).toList(),
        'staffShiftLogs': staffShiftLogs.map((s) => s.toMap()).toList(),
        'staffAttendanceLogs': staffAttendanceLogs.map((a) => a.toMap()).toList(),
        'staffPayoutLogs': staffPayoutLogs.map((p) => p.toMap()).toList(),
        'staffLeaveLogs': staffLeaveLogs.map((l) => l.toMap()).toList(),
        'coupons': coupons.map((c) => c.toMap()).toList(),
        'loyaltyRedemptions': loyaltyRedemptions,
        'nextOrderNumber': _nextOrderNumber,
        'tableCarts': tableCarts.map((k, v) => MapEntry(k, v.map((ci) => ci.toMap()).toList())),
        'tableCustomerNames': tableCustomerNames,
        'tableCustomerMobiles': tableCustomerMobiles,
      };
      await prefs.setString('pos_state', jsonEncode(data));
    } catch (e) {
      debugPrint('Local cache save error: $e');
    }
  }

  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('pos_state');
      if (raw != null) {
        final data = jsonDecode(raw);
        if (data['settings'] != null) settings = AppSettings.fromMap(data['settings']);
        if (data['categories'] != null && (data['categories'] as List).isNotEmpty) {
          categories = (data['categories'] as List).map((c) => ItemCategory.fromMap(c)).toList();
        }
        if (data['products'] != null && (data['products'] as List).isNotEmpty) {
          products = (data['products'] as List).map((p) => Product.fromMap(p)).toList();
        }
        if (data['orders'] != null) {
          orders = (data['orders'] as List).map((o) => OrderModel.fromMap(o)).toList();
        }
        if (data['tables'] != null && (data['tables'] as List).isNotEmpty) {
          tables = (data['tables'] as List).map((t) => RestaurantTable.fromMap(t)).toList();
        }
        if (data['inventory'] != null && (data['inventory'] as List).isNotEmpty) {
          inventory = (data['inventory'] as List).map((i) => InventoryItem.fromMap(i)).toList();
        }
        if (data['inventoryUsageLogs'] != null) {
          inventoryUsageLogs = (data['inventoryUsageLogs'] as List)
              .map((u) => InventoryUsageLog.fromMap(Map<String, dynamic>.from(u)))
              .toList();
        }
        if (data['purchases'] != null) {
          purchases = (data['purchases'] as List).map((p) => PurchaseItem.fromMap(p)).toList();
        }
        if (data['expenses'] != null) {
          expenses = (data['expenses'] as List).map((e) => ExpenseItem.fromMap(e)).toList();
        }
        if (data['customers'] != null) {
          customers = (data['customers'] as List).map((c) => CustomerModel.fromMap(c)).toList();
        }
        if (data['staff'] != null && (data['staff'] as List).isNotEmpty) {
          staff = (data['staff'] as List).map((s) => StaffMember.fromMap(s)).toList();
        }
        if (data['staffLoginAlerts'] != null) {
          staffLoginAlerts = (data['staffLoginAlerts'] as List)
              .map((a) => StaffLoginAlert.fromMap(a as Map<String, dynamic>))
              .toList();
        }
        if (data['staffShiftLogs'] != null) {
          staffShiftLogs = (data['staffShiftLogs'] as List)
              .map((s) => StaffShiftEntry.fromMap(Map<String, dynamic>.from(s)))
              .toList();
        }
        if (data['staffAttendanceLogs'] != null) {
          staffAttendanceLogs = (data['staffAttendanceLogs'] as List)
              .map((a) => StaffAttendanceEntry.fromMap(Map<String, dynamic>.from(a)))
              .toList();
        }
        if (data['staffPayoutLogs'] != null) {
          staffPayoutLogs = (data['staffPayoutLogs'] as List)
              .map((p) => StaffPayoutEntry.fromMap(Map<String, dynamic>.from(p)))
              .toList();
        }
        if (data['staffLeaveLogs'] != null) {
          staffLeaveLogs = (data['staffLeaveLogs'] as List)
              .map((l) => StaffLeaveEntry.fromMap(Map<String, dynamic>.from(l)))
              .toList();
        }
        if (data['coupons'] != null && (data['coupons'] as List).isNotEmpty) {
          coupons = (data['coupons'] as List).map((c) => CouponModel.fromMap(c)).toList();
        }
        if (data['loyaltyRedemptions'] != null) {
          loyaltyRedemptions = List<Map<String, dynamic>>.from(data['loyaltyRedemptions']);
        }
        if (data['nextOrderNumber'] != null) {
          _nextOrderNumber = data['nextOrderNumber'];
        }
        if (data['tableCarts'] != null && data['tableCarts'] is Map) {
          final rawMap = data['tableCarts'] as Map;
          tableCarts = rawMap.map(
            (k, v) => MapEntry(k.toString(), (v as List).map((ci) => CartItem.fromMap(ci)).toList()),
          );
        }
        if (data['tableCustomerNames'] != null) {
          tableCustomerNames = Map<String, String>.from(data['tableCustomerNames']);
        }
        if (data['tableCustomerMobiles'] != null) {
          tableCustomerMobiles = Map<String, String>.from(data['tableCustomerMobiles']);
        }
      }
    } catch (e) {
      debugPrint('Local cache load error: $e');
    }
  }
}
