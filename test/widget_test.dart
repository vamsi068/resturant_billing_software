import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:resturant_billing_software/main.dart';
import 'package:resturant_billing_software/models/category.dart';
import 'package:resturant_billing_software/models/inventory_item.dart';
import 'package:resturant_billing_software/models/inventory_usage_log.dart';
import 'package:resturant_billing_software/models/product.dart';
import 'package:resturant_billing_software/models/purchase.dart';
import 'package:resturant_billing_software/models/staff_login_alert.dart';
import 'package:resturant_billing_software/models/staff_member.dart';
import 'package:resturant_billing_software/models/staff_records.dart';
import 'package:resturant_billing_software/widgets/staff_profile_view.dart';
import 'package:resturant_billing_software/screens/billing_screen.dart';
import 'package:resturant_billing_software/screens/orders_screen.dart';
import 'package:resturant_billing_software/screens/inventory_screen.dart';
import 'package:resturant_billing_software/screens/staff_screen.dart';
import 'package:resturant_billing_software/screens/coupons_screen.dart';
import 'package:resturant_billing_software/screens/customers_screen.dart';
import 'package:resturant_billing_software/screens/purchases_screen.dart';
import 'package:resturant_billing_software/screens/menu_screen.dart';
import 'package:resturant_billing_software/screens/login_screen.dart';
import 'package:resturant_billing_software/screens/settings_screen.dart';
import 'package:resturant_billing_software/services/supabase_service.dart';
import 'package:resturant_billing_software/widgets/side_nav.dart';
import 'package:resturant_billing_software/widgets/stock_image.dart';
import 'package:resturant_billing_software/theme/app_theme.dart';

Widget createTestApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('POS smoke test - Desktop (1440x900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const RestaurantPosApp());
    await tester.pumpAndSettle();
    expect(find.byType(RestaurantPosApp), findsOneWidget);
  });

  testWidgets('POS smoke test - Mobile (390x844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const RestaurantPosApp());
    await tester.pumpAndSettle();
    expect(find.byType(RestaurantPosApp), findsOneWidget);
  });

  testWidgets('OrdersScreen renders without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const OrdersScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('InventoryScreen renders without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const InventoryScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('StaffScreen renders without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const StaffScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('CouponsScreen renders without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const CouponsScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('CustomersScreen renders without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const CustomersScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('PurchasesScreen renders without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const PurchasesScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('MenuScreen renders without error', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const MenuScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(MenuScreen), findsOneWidget);
  });

  testWidgets('Empty categories are hidden in MenuScreen and BillingScreen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevCategories = List<ItemCategory>.from(service.categories);
    final prevProducts = List<Product>.from(service.products);
    final prevActive = service.activeCategory;
    addTearDown(() {
      service.categories = prevCategories;
      service.products = prevProducts;
      service.activeCategory = prevActive;
    });

    service.categories = [
      ItemCategory(name: 'All', icon: '▦', displayOrder: 0),
      ItemCategory(name: 'Burger', icon: '🍔', displayOrder: 1),
      ItemCategory(name: 'Thick Shakes', icon: '🧋', displayOrder: 2),
      ItemCategory(name: 'Waffles', icon: '🧇', displayOrder: 3),
    ];
    service.products = [
      Product(id: 1, name: 'Veg Burger', category: 'Burger', price: 199, emoji: '🍔'),
    ];
    service.activeCategory = 'All';

    await tester.pumpWidget(createTestApp(const MenuScreen()));
    await tester.pumpAndSettle();

    expect(find.text('All (1)'), findsOneWidget);
    expect(find.text('Burger (1)'), findsOneWidget);
    expect(find.text('Thick Shakes (0)'), findsNothing);
    expect(find.text('Waffles (0)'), findsNothing);

    await tester.pumpWidget(createTestApp(const BillingScreen(searchQuery: '')));
    await tester.pumpAndSettle();

    expect(find.text('Burger'), findsWidgets);
    expect(find.text('Thick Shakes'), findsNothing);
    expect(find.text('Waffles'), findsNothing);
  });

  testWidgets('Quick Presets in Edit Dish dialog shows only menu categories and updates when adding new category',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevCategories = List<ItemCategory>.from(service.categories);
    final prevProducts = List<Product>.from(service.products);
    addTearDown(() {
      service.categories = prevCategories;
      service.products = prevProducts;
    });

    service.categories = [
      ItemCategory(name: 'All', icon: '▦', displayOrder: 0),
      ItemCategory(name: 'Burger', icon: '🍔', displayOrder: 1),
      ItemCategory(name: 'Pizza', icon: '🍕', displayOrder: 2),
      ItemCategory(name: 'Thick Shakes', icon: '🧋', displayOrder: 3),
    ];
    service.products = [
      Product(id: 1, name: 'Veg Burger', category: 'Burger', price: 199, emoji: '🍔'),
      Product(id: 2, name: 'Veg Pizza', category: 'Pizza', price: 299, emoji: '🍕'),
    ];

    await tester.pumpWidget(createTestApp(const MenuScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('Quick Presets (Click to apply):'), findsOneWidget);
    expect(find.text('🍔 Burger'), findsOneWidget);
    expect(find.text('🍕 Pizza'), findsOneWidget);
    // Categories not in menu must not appear in Quick Presets
    expect(find.text('🍗 Biryani'), findsNothing);
    expect(find.text('☕ Coffee'), findsNothing);
    expect(find.text('🍰 Cake'), findsNothing);
    expect(find.text('🧋 Thick Shakes'), findsNothing);

    // Add a new category inside the dialog and verify it appears in Quick Presets
    await tester.ensureVisible(find.text('New'));
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Category Name'), 'Momos');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Add New Category'), findsNothing);
    expect(find.text('🍽️ Momos'), findsOneWidget);
  });

  test('Product.fromMap parses Supabase menu_items columns (category_id, image_url, is_quick, description)', () {
    final p = Product.fromMap({
      'id': 3,
      'name': 'Chicken Burger',
      'category_id': 2,
      'price': 332,
      'image_url': 'https://example.com/burger.jpg',
      'is_quick': true,
      'description': 'Bestseller',
    });

    expect(p.id, 3);
    expect(p.name, 'Chicken Burger');
    expect(p.categoryId, 2);
    expect(p.price, 332.0);
    expect(p.image, 'https://example.com/burger.jpg');
    expect(p.isQuick, isTrue);
    expect(p.tag, 'Bestseller');
  });

  test('SupabaseService.buildMenuItemPayload maps Product strictly to menu_items columns', () {
    final service = SupabaseService();
    final prevCategories = List<ItemCategory>.from(service.categories);
    addTearDown(() => service.categories = prevCategories);

    service.categories = [
      ItemCategory(id: 2, name: 'Burger', icon: '🍔', displayOrder: 1),
    ];

    final payload = service.buildMenuItemPayload(
      Product(
        id: 10,
        name: 'Crispy Burger',
        category: 'Burger',
        price: 250,
        image: 'https://example.com/cb.jpg',
        isQuick: true,
        tag: 'Bestseller',
      ),
    );

    expect(payload['id'], 10);
    expect(payload['name'], 'Crispy Burger');
    expect(payload['category_id'], 2);
    expect(payload['price'], 250.0);
    expect(payload['image_url'], 'https://example.com/cb.jpg');
    expect(payload['is_quick'], true);
    expect(payload['description'], 'Bestseller');
    expect(payload.containsKey('category'), isFalse);
    expect(payload.containsKey('image'), isFalse);
    expect(payload.containsKey('quick'), isFalse);
  });

  testWidgets('MenuScreen shows empty state with no hardcoded items when menu_items is empty',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevProducts = List<Product>.from(service.products);
    addTearDown(() => service.products = prevProducts);

    service.products = [];

    await tester.pumpWidget(createTestApp(const MenuScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No dishes found.'), findsOneWidget);
    expect(find.text('All (0)'), findsOneWidget);
  });

  testWidgets('Purchases and Inventory screens show empty state and sync purchases to inventory',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevPurchases = List<PurchaseItem>.from(service.purchases);
    final prevInventory = List<InventoryItem>.from(service.inventory);
    addTearDown(() {
      service.purchases = prevPurchases;
      service.inventory = prevInventory;
    });

    service.purchases = [];
    service.inventory = [];

    await tester.pumpWidget(createTestApp(const PurchasesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No purchases recorded yet.'), findsOneWidget);

    await tester.pumpWidget(createTestApp(const InventoryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No inventory records found.'), findsOneWidget);

    // Record two purchases -> newest purchase appears first (decreasing order) in PurchasesScreen and both sync to inventory
    await service.recordPurchase(PurchaseItem(
      id: 'PUR-TEST1',
      item: 'Tomatoes',
      qty: 5.0,
      unit: 'kg',
      unitPrice: 40.0,
      total: 200.0,
      supplier: 'Local Farm',
      purchaseDate: '2026-11-26',
    ));
    await service.recordPurchase(PurchaseItem(
      id: 'PUR-TEST2',
      item: 'Onions',
      qty: 3.0,
      unit: 'kg',
      unitPrice: 30.0,
      total: 90.0,
      supplier: 'Local Farm',
      purchaseDate: '2026-11-27',
    ));

    await tester.pumpWidget(createTestApp(const PurchasesScreen()));
    await tester.pumpAndSettle();
    final tableTomatoes = find.descendant(of: find.byType(DataTable), matching: find.text('Tomatoes'));
    final tableOnions = find.descendant(of: find.byType(DataTable), matching: find.text('Onions'));
    expect(tableTomatoes, findsOneWidget);
    expect(tableOnions, findsOneWidget);
    expect(
      tester.getTopLeft(tableOnions).dy,
      lessThan(tester.getTopLeft(tableTomatoes).dy),
    );

    await tester.pumpWidget(createTestApp(const InventoryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Tomatoes'), findsOneWidget);
    expect(find.text('5.0'), findsWidgets);
    expect(find.text('Reorder Level'), findsNothing);
    expect(find.text('Reorder Reminder'), findsNothing);

    // Edit Tomatoes (index 0) in InventoryScreen, enter Used Qty = 1.5 -> Balance Qty = 5.0 - 1.5 = 3.5
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Used Qty'), '1.5');
    await tester.tap(find.text('Update Stock'));
    await tester.pumpAndSettle();

    expect(service.inventory.first.qty, 3.5);
    expect(find.text('3.5'), findsWidgets);
  });

  testWidgets('Admin & Staff login, screen authorization, and staff login alert flow',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevStaff = List<StaffMember>.from(service.staff);
    final prevCurrent = service.currentStaff;
    final prevAlerts = List<StaffLoginAlert>.from(service.staffLoginAlerts);
    addTearDown(() {
      service.staff = prevStaff;
      service.currentStaff = prevCurrent;
      service.staffLoginAlerts = prevAlerts;
    });

    service.staff = [];
    service.staffLoginAlerts = [];
    service.currentStaff = null;

    // 1. When staff table is empty, LoginScreen shows First-Time Admin Setup (zero hardcoded staff)
    await tester.pumpWidget(const RestaurantPosApp());
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('First-Time Admin Setup'), findsOneWidget);
    expect(find.textContaining('Default Admin'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Admin Name'), 'Owner Admin');
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'owner@pos.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password (min 6 characters)'), 'admin123');
    await tester.tap(find.text('Create Admin Account'));
    await tester.pumpAndSettle();

    expect(find.byType(MainPosLayout), findsOneWidget);
    final adminNav = find.byType(SideNav);
    expect(find.descendant(of: adminNav, matching: find.text('Dashboard')), findsOneWidget);
    expect(find.descendant(of: adminNav, matching: find.text('Staff')), findsOneWidget);
    expect(find.descendant(of: adminNav, matching: find.text('Settings')), findsOneWidget);

    // 2. Admin creates a staff member with email/password and only Billing & Orders access
    await service.addOrUpdateStaff(
      StaffMember(
        name: 'Ravi Teja',
        email: 'ravi@pos.com',
        role: 'Cashier',
        loginId: 'ravi@pos.com',
        password: 'pass123',
        permissions: ['billing', 'orders'],
      ),
    );
    service.logout();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    // 3. Staff logs in -> only Billing & Orders appear in SideNav, and Admin receives a login alert
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'ravi@pos.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'pass123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(MainPosLayout), findsOneWidget);
    final staffNav = find.byType(SideNav);
    expect(find.descendant(of: staffNav, matching: find.text('Billing')), findsOneWidget);
    expect(find.descendant(of: staffNav, matching: find.text('Orders')), findsOneWidget);
    expect(find.descendant(of: staffNav, matching: find.text('Dashboard')), findsNothing);
    expect(find.descendant(of: staffNav, matching: find.text('Reports')), findsNothing);
    expect(find.descendant(of: staffNav, matching: find.text('Settings')), findsNothing);
    expect(find.descendant(of: staffNav, matching: find.text('Staff')), findsNothing);

    expect(service.staffLoginAlerts.length, 1);
    expect(service.staffLoginAlerts.first.staffEmail, 'ravi@pos.com');
    expect(service.staffLoginAlerts.first.isRead, isFalse);

    // 4. Admin logs back in -> gets staff login alert notification
    service.logout();
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'owner@pos.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'admin123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(service.unreadStaffLoginAlertsCount, 1);
    expect(find.textContaining('Staff Login Alert: Ravi Teja'), findsOneWidget);
  });

  testWidgets('LoginScreen allows Admin setup when DB staff rows lack email/auth', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevStaff = List<StaffMember>.from(service.staff);
    final prevCurrent = service.currentStaff;
    addTearDown(() {
      service.staff = prevStaff;
      service.currentStaff = prevCurrent;
    });

    // Simulate existing DB rows from staff table before email/auth columns exist
    service.staff = [
      StaffMember.fromMap({'id': 1, 'name': 'admin', 'phone': '9491171816', 'role': 'Admin', 'status': 'Active'}),
      StaffMember.fromMap({'id': 2, 'name': 'keerthi', 'phone': '6302722128', 'role': 'Manager', 'status': 'Present'}),
    ];
    service.currentStaff = null;

    await tester.pumpWidget(const RestaurantPosApp());
    await tester.pumpAndSettle();

    expect(find.text('First-time setup? Register Admin Account in Auth & Staff'), findsOneWidget);
    await tester.tap(find.text('First-time setup? Register Admin Account in Auth & Staff'));
    await tester.pumpAndSettle();

    expect(find.text('First-Time Admin Setup'), findsOneWidget);
  });

  testWidgets('Purchases and Inventory show Image columns and item usage/balance graph', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevPurchases = List<PurchaseItem>.from(service.purchases);
    final prevInventory = List<InventoryItem>.from(service.inventory);
    final prevUsageLogs = List<InventoryUsageLog>.from(service.inventoryUsageLogs);
    addTearDown(() {
      service.purchases = prevPurchases;
      service.inventory = prevInventory;
      service.inventoryUsageLogs = prevUsageLogs;
    });

    service.purchases = [];
    service.inventory = [];
    service.inventoryUsageLogs = [];

    // 1. Record a purchase with an image -> synced into both purchases and inventory
    await service.recordPurchase(
      PurchaseItem(
        id: 'PUR-IMG-1',
        item: 'Basmati Rice',
        qty: 5.0,
        unit: 'kg',
        unitPrice: 80.0,
        total: 400.0,
        supplier: 'Grain Co',
        purchaseDate: '2026-11-28',
        paymentStatus: 'Paid',
        image: 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7',
      ),
    );

    expect(service.inventory.length, 1);
    expect(service.inventory.first.image, startsWith('data:image/gif'));

    // 2. PurchasesScreen renders Image column between Item and Quantity
    await tester.pumpWidget(createTestApp(const PurchasesScreen()));
    await tester.pumpAndSettle();

    final purchaseTable = tester.widget<DataTable>(find.byType(DataTable));
    final purchaseHeaders = purchaseTable.columns
        .map((c) => ((c.label as SizedBox).child as Text).data)
        .toList();
    expect(purchaseHeaders.indexOf('Item') + 1, purchaseHeaders.indexOf('Image'));
    expect(purchaseHeaders.indexOf('Image') + 1, purchaseHeaders.indexOf('Quantity'));
    expect(find.byType(StockImage), findsWidgets);

    // 3. InventoryScreen renders Image column between Product and Quantity & logs usage on deduction
    await tester.pumpWidget(createTestApp(const InventoryScreen()));
    await tester.pumpAndSettle();

    final invTable = tester.widget<DataTable>(find.byType(DataTable));
    final invHeaders = invTable.columns
        .map((c) => ((c.label as SizedBox).child as Text).data)
        .toList();
    expect(invHeaders.indexOf('Product') + 1, invHeaders.indexOf('Image'));
    expect(invHeaders.indexOf('Image') + 1, invHeaders.indexOf('Quantity'));
    expect(find.byType(StockImage), findsWidgets);

    // Deduct 1.5 kg usage via Edit -> Update Stock
    await tester.tap(find.byTooltip('Edit Stock').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Used Qty'), '1.5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update Stock'));
    await tester.pumpAndSettle();

    expect(service.inventory.first.qty, 3.5);
    expect(service.inventoryUsageLogs.length, 1);
    expect(service.inventoryUsageLogs.first.usedQty, 1.5);
    expect(service.inventoryUsageLogs.first.balanceQty, 3.5);

    // 4. Pressing on the item in Inventory opens Use & Balance Graph dialog
    await tester.tap(find.text('Basmati Rice'));
    await tester.pumpAndSettle();

    expect(find.text('Use & Balance Graph'), findsOneWidget);
    expect(find.text('Total Purchased'), findsOneWidget);
    expect(find.text('Total Used'), findsOneWidget);
    expect(find.text('Balance Qty'), findsOneWidget);
    expect(find.text('5 kg'), findsOneWidget);
    expect(find.text('1.5 kg'), findsOneWidget);
    expect(find.text('3.5 kg'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  test('Admin and Staff registration send real Supabase Auth signUp requests without PKCE failure', () async {
    SharedPreferences.setMockInitialValues({});
    final service = SupabaseService();
    final prevStaff = List<StaffMember>.from(service.staff);
    final prevCurrent = service.currentStaff;
    final prevFactory = service.debugAuthClientFactory;
    addTearDown(() {
      service.staff = prevStaff;
      service.currentStaff = prevCurrent;
      service.debugAuthClientFactory = prevFactory;
    });

    service.staff = [];
    service.currentStaff = null;

    final capturedBodies = <Map<String, dynamic>>[];
    int statusCodeToReturn = 200;
    Map<String, dynamic> Function(Map<String, dynamic>) responseBuilder = (body) => {
          'id': 'user-${capturedBodies.length}',
          'aud': 'authenticated',
          'role': 'authenticated',
          'email': body['email'],
          'confirmation_sent_at': '2026-11-28T10:00:00Z',
          'user_metadata': body['data'] ?? {},
        };

    final fakeOverrides = _FakeAuthHttpOverrides(
      onPost: (uri, body) {
        if (uri.path.endsWith('/auth/v1/signup')) {
          capturedBodies.add(body);
          return (statusCode: statusCodeToReturn, body: responseBuilder(body));
        }
        return (statusCode: 200, body: <String, dynamic>{});
      },
    );

    await HttpOverrides.runZoned(() async {
      service.debugAuthClientFactory = () => SupabaseClient(
            service.supabaseUrl,
            service.supabaseAnonKey,
            authOptions: const AuthClientOptions(
              autoRefreshToken: false,
              authFlowType: AuthFlowType.implicit,
            ),
          );

      // 1. Register Initial Admin -> sends /auth/v1/signup cleanly
      final adminErr = await service.createInitialAdmin(
        name: 'Vamsi Admin',
        email: 'vamsi@example.com',
        password: 'password123',
      );
      expect(adminErr, isNull);
      expect(service.lastAuthSucceeded, isTrue);
      expect(capturedBodies.length, 1);
      expect(capturedBodies.last['email'], 'vamsi@example.com');
      expect(capturedBodies.last['password'], 'password123');
      expect((capturedBodies.last['data'] as Map)['role'], 'Admin');

      // 2. Register Staff member -> sends /auth/v1/signup cleanly
      final staffErr = await service.addOrUpdateStaff(
        StaffMember(
          name: 'Keerthi',
          email: 'keerthi@example.com',
          role: 'Manager',
          loginId: 'keerthi@example.com',
          password: 'staffpass123',
        ),
        registerAuth: true,
      );
      expect(staffErr, isNull);
      expect(service.lastAuthSucceeded, isTrue);
      expect(capturedBodies.length, 2);
      expect(capturedBodies.last['email'], 'keerthi@example.com');
      expect((capturedBodies.last['data'] as Map)['role'], 'Manager');

      // 3. When Supabase Auth rejects signup, createInitialAdmin returns the Auth error instead of swallowing it
      statusCodeToReturn = 400;
      responseBuilder = (_) => {'code': 400, 'error_code': 'signup_disabled', 'msg': 'Signups not allowed for this instance'};
      final rejectedErr = await service.createInitialAdmin(
        name: 'Second Admin',
        email: 'bad@example.com',
        password: 'password123',
      );
      expect(rejectedErr, isNotNull);
      expect(service.lastAuthSucceeded, isFalse);
    }, createHttpClient: (_) => fakeOverrides.createFakeHttpClient());
  });

  testWidgets('MenuScreen optional variants save & roundtrip and BillingScreen selects variants', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevProducts = List<Product>.from(service.products);
    final prevCart = List.from(service.cart);
    addTearDown(() {
      service.products = prevProducts;
      service.cart
        ..clear()
        ..addAll(prevCart.cast());
    });

    service.cart.clear();
    service.products = [
      Product(id: 1, name: 'Chicken Noodles', category: 'Noodles', price: 199),
      Product(id: 2, name: 'Plain Water', category: 'Noodles', price: 20),
    ];

    await tester.pumpWidget(createTestApp(const MenuScreen()));
    await tester.pumpAndSettle();

    // Edit Chicken Noodles and add optional Small + Large variants
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('Variants / Sizes (Optional)'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Small'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Large'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Update Dish'));
    await tester.pumpAndSettle();

    expect(service.products.first.variants.length, 2);
    expect(service.products.first.variants.map((v) => v.name).toList(), ['Small', 'Large']);
    expect(service.products[1].variants, isEmpty);

    // Payload roundtrip preserves variants via description encoding even without DB variants column
    final payload = service.buildMenuItemPayload(service.products.first);
    final hydrated = Product.fromMap(payload);
    expect(hydrated.variants.length, 2);
    expect(hydrated.variants.first.name, 'Small');

    // BillingScreen: tapping dish with variants opens variant picker; distinct variants create separate cart lines
    await tester.pumpWidget(createTestApp(const BillingScreen(searchQuery: '')));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('Select Variant — Chicken Noodles'), findsOneWidget);
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();

    expect(service.cart.length, 1);
    expect(service.cart.first.product.name, 'Chicken Noodles (Large)');
  });

  testWidgets('StaffScreen supports daily Shift Schedule / OT and Customer-style View Profile', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final service = SupabaseService();
    final prevStaff = List<StaffMember>.from(service.staff);
    final prevCurrent = service.currentStaff;
    final prevShifts = List<StaffShiftEntry>.from(service.staffShiftLogs);
    final prevAttendance = List<StaffAttendanceEntry>.from(service.staffAttendanceLogs);
    final prevPayouts = List<StaffPayoutEntry>.from(service.staffPayoutLogs);
    final prevLeaves = List<StaffLeaveEntry>.from(service.staffLeaveLogs);
    addTearDown(() {
      service.staff = prevStaff;
      service.currentStaff = prevCurrent;
      service.staffShiftLogs = prevShifts;
      service.staffAttendanceLogs = prevAttendance;
      service.staffPayoutLogs = prevPayouts;
      service.staffLeaveLogs = prevLeaves;
    });

    final admin = StaffMember(id: 1, name: 'Vamsi', email: 'vamsi@pos.com', role: 'Admin', salary: 35000);
    final keerthi = StaffMember(id: 2, name: 'Keerthi', email: 'keerthi@pos.com', role: 'Manager', phone: '6302722128', salary: 20500);
    service.staff = [admin, keerthi];
    service.currentStaff = admin;
    service.staffShiftLogs = [
      const StaffShiftEntry(
        id: 'SHF-1',
        staffKey: 'id:2',
        staffName: 'Keerthi',
        date: '2026-11-28',
        shiftType: 'Replacement',
        shiftTime: '2:00 PM – 10:00 PM',
        replacedStaffName: 'Ravi',
      ),
    ];
    service.staffAttendanceLogs = [
      const StaffAttendanceEntry(
        id: 'ATT-1',
        staffKey: 'id:2',
        staffName: 'Keerthi',
        date: '2026-11-28',
        status: 'Present',
      ),
    ];
    service.staffPayoutLogs = [
      const StaffPayoutEntry(
        id: 'PAY-1',
        staffKey: 'id:2',
        staffName: 'Keerthi',
        date: '2026-11-28',
        amount: 10000,
        payoutType: 'Advance',
        paymentMode: 'UPI',
      ),
    ];
    service.staffLeaveLogs = [
      const StaffLeaveEntry(
        id: 'LVE-1',
        staffKey: 'id:2',
        staffName: 'Keerthi',
        fromDate: '2026-11-20',
        toDate: '2026-11-21',
        leaveType: 'Casual Leave',
        status: 'Approved',
      ),
    ];

    await tester.pumpWidget(createTestApp(const StaffScreen()));
    await tester.pumpAndSettle();

    // Verify Shift Schedule / OT tab shows alternate/replacement/OT entries
    await tester.tap(find.text('Shift Schedule / OT'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Replacing: Ravi'), findsOneWidget);

    // Back to Staff List and tap View Profile for Keerthi
    await tester.tap(find.text('Staff List').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Profile').last);
    await tester.pumpAndSettle();

    expect(find.byType(StaffProfileView), findsOneWidget);
    expect(find.text('Back to Staff Directory'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Attendance & Shifts'), findsWidgets);
    expect(find.text('Payouts'), findsOneWidget);
    expect(find.text('Leaves'), findsOneWidget);
    expect(find.text('Payout Summary'), findsOneWidget);

    // Switch to Payouts & Leaves tabs
    await tester.tap(find.text('Payouts'));
    await tester.pumpAndSettle();
    expect(find.text('Salary & Bonus Payouts'), findsOneWidget);

    await tester.tap(find.text('Leaves'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Casual Leave'), findsOneWidget);

    await tester.tap(find.text('Back to Staff Directory'));
    await tester.pumpAndSettle();
    expect(find.byType(StaffProfileView), findsNothing);
  });

  testWidgets('SettingsScreen Theme & Branding renders without dropdown assertion for bannerAutoSlideSeconds=4', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestApp(const SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Theme & Branding'));
    await tester.pumpAndSettle();

    expect(find.text('Theme, Typography & Daily Offers Banner'), findsOneWidget);
    expect(find.text('Every 4 Seconds (Default)'), findsOneWidget);
  });
}

class _FakeAuthHttpOverrides {
  final ({int statusCode, Map<String, dynamic> body}) Function(Uri uri, Map<String, dynamic> body) onPost;
  _FakeAuthHttpOverrides({required this.onPost});

  HttpClient createFakeHttpClient() => _FakeHttpClient(onPost);
}

class _FakeHttpClient implements HttpClient {
  final ({int statusCode, Map<String, dynamic> body}) Function(Uri uri, Map<String, dynamic> body) onPost;
  _FakeHttpClient(this.onPost);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpClientRequest(method, url, onPost);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  final String method;
  final Uri url;
  final ({int statusCode, Map<String, dynamic> body}) Function(Uri uri, Map<String, dynamic> body) onPost;
  final List<int> _buffer = [];
  @override
  final HttpHeaders headers = _FakeHttpHeaders();
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  int contentLength = -1;

  _FakeHttpClientRequest(this.method, this.url, this.onPost);

  @override
  void add(List<int> data) => _buffer.addAll(data);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _buffer.addAll(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async {
    final decoded = _buffer.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(utf8.decode(_buffer)) as Map);
    final res = onPost(url, decoded);
    return _FakeHttpClientResponse(res.statusCode, utf8.encode(jsonEncode(res.body)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _map[name.toLowerCase()] = [value.toString()];
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _map.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }

  @override
  String? value(String name) => _map[name.toLowerCase()]?.firstOrNull;

  @override
  void forEach(void Function(String name, List<String> values) action) => _map.forEach(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  final int statusCode;
  final List<int> _bytes;
  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  _FakeHttpClientResponse(this.statusCode, this._bytes);

  @override
  int get contentLength => _bytes.length;

  @override
  String get reasonPhrase => statusCode < 400 ? 'OK' : 'Error';

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => true;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
