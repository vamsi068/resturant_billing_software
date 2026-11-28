import 'package:flutter/material.dart';
import '../models/staff_member.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class SideNav extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onDestinationSelected;
  final bool isDrawer;

  const SideNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.isDrawer = false,
  });

  static const Map<String, IconData> _iconByKey = {
    'dashboard': Icons.dashboard_outlined,
    'billing': Icons.shopping_cart_outlined,
    'orders': Icons.receipt_long_outlined,
    'tables': Icons.table_restaurant_outlined,
    'menu': Icons.restaurant_menu_outlined,
    'inventory': Icons.inventory_2_outlined,
    'purchases': Icons.shopping_bag_outlined,
    'reports': Icons.bar_chart_outlined,
    'customers': Icons.people_outline,
    'staff': Icons.badge_outlined,
    'coupons': Icons.local_offer_outlined,
    'settings': Icons.settings_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = !isDrawer && screenWidth < 1050;

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final visibleItems = PosScreens.all
            .where((screen) => service.canAccessScreen(screen.key))
            .toList();

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: isDrawer ? 250 : (isCompact ? 62 : 175),
          color: AppTheme.ink,
          child: SafeArea(
            child: Column(
              children: [
                if (isDrawer)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFF23303E))),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppTheme.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.restaurant, color: AppTheme.orange, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            service.settings.restaurantName,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.symmetric(horizontal: isCompact ? 6 : 10),
                    itemCount: visibleItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (context, i) {
                      final item = visibleItems[i];
                      final isActive = selectedIndex == item.index;
                      final icon = _iconByKey[item.key] ?? Icons.circle_outlined;

                      return Tooltip(
                        message: isCompact ? item.title : '',
                        waitDuration: const Duration(milliseconds: 300),
                        child: InkWell(
                          onTap: () => onDestinationSelected(item.index),
                          borderRadius: BorderRadius.circular(9),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            height: 48,
                            padding: EdgeInsets.symmetric(horizontal: isCompact ? 0 : 14),
                            decoration: BoxDecoration(
                              color: isActive ? AppTheme.orange : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: isCompact
                                ? Center(
                                    child: Icon(
                                      icon,
                                      size: 22,
                                      color: isActive ? Colors.white : const Color(0xFFC4CBD3),
                                    ),
                                  )
                                : Row(
                                    children: [
                                      Icon(
                                        icon,
                                        size: 20,
                                        color: isActive ? Colors.white : const Color(0xFFC4CBD3),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: TextStyle(
                                            color: isActive ? Colors.white : const Color(0xFFE2E7ED),
                                            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                            fontSize: 13,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(isCompact ? 12 : 14),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFF23303E))),
                  ),
                  child: isCompact
                      ? Tooltip(
                          message: service.isConnected ? 'Supabase Online' : 'Local Standby',
                          child: Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: service.isConnected ? const Color(0xFF5DE2A0) : AppTheme.orange,
                              ),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: service.isConnected ? const Color(0xFF5DE2A0) : AppTheme.orange,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                service.isConnected ? 'System Online' : 'Local Standby',
                                style: const TextStyle(
                                  color: Color(0xFFD2D9DF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
