import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class TopBar extends StatefulWidget {
  final TextEditingController searchController;
  final Function(String) onSearchChanged;
  final Function(int) onNavigate;

  const TopBar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onNavigate,
  });

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  late Timer _clockTimer;
  String _currentTime = '';
  String _currentDate = '';

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) => _updateClock());
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  void _updateClock() {
    final now = DateTime.now();
    setState(() {
      _currentTime = DateFormat('hh:mm a').format(now);
      _currentDate = DateFormat('dd MMM yyyy').format(now);
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final lowStockItems = service.inventory.where((i) => i.isLowStock).toList();

        return LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 1100;
            final isMobile = constraints.maxWidth < 700;

            return Container(
              height: 72,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const BoxDecoration(
                color: AppTheme.topBarBg,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Mobile Drawer Hamburger Button
                  if (isMobile) ...[
                    Builder(
                      builder: (ctx) => IconButton(
                        icon: const Icon(Icons.menu, color: Colors.white, size: 24),
                        tooltip: 'Open Menu',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        onPressed: () => Scaffold.of(ctx).openDrawer(),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  // Brand Logo / Icon
                  InkWell(
                    onTap: () => widget.onNavigate(service.firstAllowedScreenIndex),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.restaurant, color: AppTheme.orange, size: 24),
                        ),
                        if (!isMobile) ...[
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: service.settings.restaurantName.split(' ').first,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const TextSpan(text: ' '),
                                    TextSpan(
                                      text: service.settings.restaurantName.split(' ').skip(1).join(' '),
                                      style: const TextStyle(
                                        color: AppTheme.orange,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isCompact)
                                Text(
                                  service.settings.headerSideHeading.toUpperCase(),
                                  style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 9,
                                    letterSpacing: 2,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(width: 14),

                  // Search Bar
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 340),
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TextField(
                        controller: widget.searchController,
                        onChanged: widget.onSearchChanged,
                        style: const TextStyle(fontSize: 13, color: AppTheme.ink),
                        decoration: InputDecoration(
                          hintText: 'Search dishes...',
                          prefixIcon: const Icon(Icons.search, color: AppTheme.muted, size: 18),
                          suffixIcon: widget.searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16),
                                  onPressed: () {
                                    widget.searchController.clear();
                                    widget.onSearchChanged('');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Order Modes Toggle
                  if (!isMobile)
                    Container(
                      height: 42,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF222C37),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _modeButton(service, 'Dine In', Icons.table_restaurant, isCompact),
                          _modeButton(service, 'Takeaway', Icons.takeout_dining, isCompact),
                          _modeButton(service, 'Delivery', Icons.delivery_dining, isCompact),
                        ],
                      ),
                    ),

                  const Spacer(),

                  // Notification Bell (Staff Login Alerts for Admin, Low Stock & 7-Day Expiring Coupons)
                  Builder(
                    builder: (context) {
                      final expiringCoupons = service.expiringCouponsWithin7Days;
                      final loginAlerts = service.isAdmin ? service.staffLoginAlerts : const [];
                      final unreadLoginAlerts = service.unreadStaffLoginAlertsCount;
                      final totalAlerts = unreadLoginAlerts + lowStockItems.length + expiringCoupons.length;

                      return PopupMenuButton<dynamic>(
                        offset: const Offset(0, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFF222C37),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
                            ),
                            if (totalAlerts > 0)
                              Positioned(
                                top: -4,
                                right: -4,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$totalAlerts',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        itemBuilder: (context) {
                          return <PopupMenuEntry<dynamic>>[
                            PopupMenuItem(
                              enabled: false,
                              child: Row(
                                children: [
                                  const Text('POS Alerts & Notifications', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink)),
                                  const Spacer(),
                                  if (totalAlerts > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.dangerBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$totalAlerts alerts',
                                        style: const TextStyle(color: AppTheme.danger, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),

                            // 0. Staff Login Alerts (Admin Only)
                            if (service.isAdmin && loginAlerts.isNotEmpty) ...[
                              PopupMenuItem(
                                enabled: false,
                                child: Row(
                                  children: [
                                    Text(
                                      '🔔 STAFF LOGIN ALERTS ($unreadLoginAlerts unread)',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.orange),
                                    ),
                                  ],
                                ),
                              ),
                              ...loginAlerts.take(5).map((alert) {
                                final timeStr = DateFormat('hh:mm a, dd MMM').format(alert.loginAt);
                                return PopupMenuItem(
                                  onTap: () => widget.onNavigate(9),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.person_pin_circle_outlined,
                                        color: alert.isRead ? AppTheme.muted : AppTheme.orange,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${alert.staffName} (${alert.staffRole}) logged in · $timeStr',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: alert.isRead ? FontWeight.normal : FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              if (unreadLoginAlerts > 0)
                                PopupMenuItem(
                                  onTap: () => service.markAllStaffLoginAlertsRead(),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.done_all, size: 16, color: AppTheme.success),
                                      SizedBox(width: 8),
                                      Text('Mark staff alerts as read', style: TextStyle(fontSize: 12, color: AppTheme.success, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              const PopupMenuDivider(),
                            ],

                            // 1. Expiring Coupons Section
                            if (expiringCoupons.isNotEmpty) ...[
                              PopupMenuItem(
                                enabled: false,
                                child: Text('⚠️ COUPONS EXPIRING SOON (${expiringCoupons.length})', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange)),
                              ),
                              ...expiringCoupons.map((c) {
                                return PopupMenuItem(
                                  onTap: () {
                                    if (service.canAccessScreen('coupons')) {
                                      widget.onNavigate(10);
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      const Icon(Icons.alarm, color: Colors.amber, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${c.code} (${c.discount.toInt()}% OFF) - ${c.daysUntilExpiry}d left!',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const Icon(Icons.arrow_forward_ios, size: 12, color: AppTheme.muted),
                                    ],
                                  ),
                                );
                              }),
                              const PopupMenuDivider(),
                            ],

                            // 2. Low Stock Section
                            if (lowStockItems.isNotEmpty) ...[
                              PopupMenuItem(
                                enabled: false,
                                child: Text('📦 LOW STOCK ALERTS (${lowStockItems.length})', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red)),
                              ),
                              ...lowStockItems.map((item) {
                                return PopupMenuItem(
                                  onTap: () {
                                    if (service.canAccessScreen('inventory')) {
                                      widget.onNavigate(5);
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${item.name} (${item.qty} ${item.unit} left)',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],

                            if (totalAlerts == 0 && (!service.isAdmin || loginAlerts.isEmpty))
                              const PopupMenuItem(
                                enabled: false,
                                child: Text('✓ Everything is up to date!'),
                              ),
                          ];
                        },
                      );
                    },
                  ),

                  const SizedBox(width: 14),

                  // Staff Profile & Role Switcher
                  PopupMenuButton<dynamic>(
                    offset: const Offset(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    itemBuilder: (context) => <PopupMenuEntry<dynamic>>[
                      PopupMenuItem(
                        enabled: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.currentStaff?.name ?? 'User',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink),
                            ),
                            Text(
                              service.currentStaff?.effectiveEmail ?? '',
                              style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        onTap: () => _showStaffLoginDialog(context, service),
                        child: const Row(
                          children: [
                            Icon(Icons.swap_horiz, size: 18, color: AppTheme.orange),
                            SizedBox(width: 10),
                            Text('Switch User / Shift', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      if (service.canAccessScreen('staff'))
                        PopupMenuItem(
                          onTap: () => widget.onNavigate(9),
                          child: const Row(
                            children: [
                              Icon(Icons.badge_outlined, size: 18, color: AppTheme.ink),
                              SizedBox(width: 10),
                              Text('Staff Directory', style: TextStyle(fontSize: 13)),
                            ],
                          ),
                        ),
                      if (service.canAccessScreen('settings'))
                        PopupMenuItem(
                          onTap: () => widget.onNavigate(11),
                          child: const Row(
                            children: [
                              Icon(Icons.settings_outlined, size: 18, color: AppTheme.ink),
                              SizedBox(width: 10),
                              Text('POS Settings', style: TextStyle(fontSize: 13)),
                            ],
                          ),
                        ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        onTap: () => service.logout(),
                        child: const Row(
                          children: [
                            Icon(Icons.logout, size: 18, color: Colors.red),
                            SizedBox(width: 10),
                            Text('Logout', style: TextStyle(fontSize: 13, color: Colors.red, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2A3644),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            service.currentStaff != null && service.currentStaff!.name.isNotEmpty
                                ? service.currentStaff!.name.substring(0, service.currentStaff!.name.length > 2 ? 2 : service.currentStaff!.name.length).toUpperCase()
                                : 'AD',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                        if (!isCompact) ...[
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.currentStaff?.name ?? 'Admin',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${service.currentStaff?.role ?? "Manager"} • Active',
                                style: const TextStyle(color: AppTheme.muted, fontSize: 10),
                              ),
                            ],
                          ),
                          const Icon(Icons.keyboard_arrow_down, color: AppTheme.muted, size: 16),
                        ],
                      ],
                    ),
                  ),

                  if (!isCompact) ...[
                    const SizedBox(width: 16),
                    // Digital Clock
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _currentTime,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        Text(
                          _currentDate,
                          style: const TextStyle(color: AppTheme.muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _modeButton(SupabaseService service, String mode, IconData icon, bool compact) {
    final isActive = service.orderMode == mode;
    return InkWell(
      onTap: () => service.setOrderMode(mode),
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.orange : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive ? Colors.white : AppTheme.muted,
            ),
            if (!compact) ...[
              const SizedBox(width: 5),
              Text(
                mode,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white70,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showStaffLoginDialog(BuildContext context, SupabaseService service) {
    final idCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String errorMsg = '';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: const Row(
                children: [
                  Icon(Icons.badge, color: AppTheme.orange, size: 22),
                  SizedBox(width: 10),
                  Text('Switch User / Staff Login', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Log in with your Email (or Login ID) and Password.',
                      style: TextStyle(fontSize: 13, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: idCtrl,
                      decoration: const InputDecoration(labelText: 'Email or Login ID', isDense: true),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password', isDense: true),
                    ),
                    if (errorMsg.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(errorMsg, style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    final ok = await service.loginWithAlert(idCtrl.text, passCtrl.text);
                    if (!ctx.mounted) return;
                    if (ok) {
                      Navigator.pop(ctx);
                      widget.onNavigate(service.firstAllowedScreenIndex);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Logged in as ${service.currentStaff!.name} (${service.currentStaff!.role})')),
                      );
                    } else {
                      setDialogState(() {
                        errorMsg = 'Invalid Email/Login ID or Password.';
                      });
                    }
                  },
                  child: const Text('Login'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
