import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';
import 'widgets/top_bar.dart';
import 'widgets/side_nav.dart';
import 'screens/dashboard_screen.dart';
import 'screens/billing_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/tables_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/inventory_screen.dart';
import 'screens/purchases_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/staff_screen.dart';
import 'screens/coupons_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/login_screen.dart';
import 'models/staff_member.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized successfully');
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  // Initialize Supabase & Local Cache
  final supabaseService = SupabaseService();
  await supabaseService.init();

  runApp(const RestaurantPosApp());
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class RestaurantPosApp extends StatefulWidget {
  const RestaurantPosApp({super.key});

  @override
  State<RestaurantPosApp> createState() => _RestaurantPosAppState();
}

class _RestaurantPosAppState extends State<RestaurantPosApp> {
  String _cachedAccent = '#ff6818';
  String _cachedTitle = 'Sri Tabemashou';
  String _cachedFont = 'Poppins';

  @override
  void initState() {
    super.initState();
    final service = SupabaseService();
    _cachedAccent = service.settings.accentColor;
    _cachedTitle = service.settings.restaurantName;
    _cachedFont = service.settings.fontFamily;
    service.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    SupabaseService().removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    final service = SupabaseService();
    if (_cachedAccent != service.settings.accentColor ||
        _cachedTitle != service.settings.restaurantName ||
        _cachedFont != service.settings.fontFamily) {
      setState(() {
        _cachedAccent = service.settings.accentColor;
        _cachedTitle = service.settings.restaurantName;
        _cachedFont = service.settings.fontFamily;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Color accentColor = AppTheme.orange;
    try {
      final hex = _cachedAccent.replaceAll('#', '');
      accentColor = Color(int.parse('FF$hex', radix: 16));
    } catch (_) {}

    final service = SupabaseService();
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        return MaterialApp(
          title: '$_cachedTitle POS',
          debugShowCheckedModeBanner: false,
          scrollBehavior: AppScrollBehavior(),
          theme: AppTheme.lightTheme(accentColor: accentColor, fontFamily: _cachedFont),
          home: service.isLoggedIn ? const MainPosLayout() : const LoginScreen(),
        );
      },
    );
  }
}

class MainPosLayout extends StatefulWidget {
  const MainPosLayout({super.key});

  @override
  State<MainPosLayout> createState() => _MainPosLayoutState();
}

class _MainPosLayoutState extends State<MainPosLayout> {
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _currentSearch = '';
  final Set<String> _announcedAlertIds = {};

  @override
  void initState() {
    super.initState();
    final service = SupabaseService();
    _currentIndex = service.firstAllowedScreenIndex;
    service.addListener(_onServiceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndAnnounceStaffLogins();
      _checkAndAnnounceAuthNotice();
    });
  }

  void _checkAndAnnounceAuthNotice() {
    if (!mounted) return;
    final service = SupabaseService();
    final notice = service.lastAuthNotice.trim();
    if (notice.isEmpty) return;
    service.lastAuthNotice = '';
    if (notice.startsWith('Offline mode:') && service.unreadStaffLoginAlertsCount > 0) {
      return;
    }
    if (service.client == null && notice.startsWith('Offline mode:')) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: service.lastAuthSucceeded ? AppTheme.success : Colors.red,
        duration: const Duration(seconds: 6),
        content: Text(notice),
      ),
    );
  }

  void _onServiceChanged() {
    if (!mounted) return;
    final service = SupabaseService();
    final currentKey = PosScreens.keyAt(_currentIndex);
    if (service.isLoggedIn && !service.canAccessScreen(currentKey)) {
      setState(() {
        _currentIndex = service.firstAllowedScreenIndex;
      });
    }
    _checkAndAnnounceStaffLogins();
  }

  void _checkAndAnnounceStaffLogins() {
    if (!mounted) return;
    final service = SupabaseService();
    if (!service.isAdmin) return;
    final unread = service.staffLoginAlerts
        .where((a) => !a.isRead && !_announcedAlertIds.contains(a.id))
        .toList();
    if (unread.isEmpty) return;

    for (final a in unread) {
      _announcedAlertIds.add(a.id);
    }

    final latest = unread.first;
    final timeStr =
        '${latest.loginAt.hour.toString().padLeft(2, '0')}:${latest.loginAt.minute.toString().padLeft(2, '0')}';
    final msg = unread.length == 1
        ? '🔔 Staff Login Alert: ${latest.staffName} (${latest.staffEmail} · ${latest.staffRole}) logged in at $timeStr'
        : '🔔 ${unread.length} New Staff Login Alerts (latest: ${latest.staffName} at $timeStr)';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.ink,
        duration: const Duration(seconds: 6),
        content: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        action: SnackBarAction(
          label: 'Mark Read',
          textColor: AppTheme.orange,
          onPressed: () => service.markAllStaffLoginAlertsRead(),
        ),
      ),
    );
  }

  void _navigateTo(int index) {
    final service = SupabaseService();
    final key = PosScreens.keyAt(index);
    if (!service.canAccessScreen(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text('Access Denied: Admin has not granted access to ${PosScreens.titleAt(index)}.'),
        ),
      );
      return;
    }

    setState(() {
      _currentIndex = index;
    });
  }

  @override
  void dispose() {
    SupabaseService().removeListener(_onServiceChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(onNavigate: _navigateTo),
      BillingScreen(searchQuery: _currentSearch),
      const OrdersScreen(),
      TablesScreen(onNavigate: _navigateTo),
      const MenuScreen(),
      const InventoryScreen(),
      const PurchasesScreen(),
      const ReportsScreen(),
      const CustomersScreen(),
      const StaffScreen(),
      const CouponsScreen(),
      const SettingsScreen(),
    ];

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 700;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      drawer: isMobile
          ? Drawer(
              backgroundColor: AppTheme.ink,
              child: SideNav(
                selectedIndex: _currentIndex,
                onDestinationSelected: (index) {
                  Navigator.pop(context);
                  _navigateTo(index);
                },
                isDrawer: true,
              ),
            )
          : null,
      body: Column(
        children: [
          // Fixed Top Bar
          TopBar(
            searchController: _searchController,
            onSearchChanged: (val) {
              setState(() {
                _currentSearch = val;
              });
            },
            onNavigate: _navigateTo,
          ),

          // Main Body: Left SideNav (hidden on mobile, compact on tablet, full on desktop) + Screen
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isMobile)
                  SideNav(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _navigateTo,
                  ),

                // Active Screen Content (IndexedStack preserves state for 0ms transitions)
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: screens,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
