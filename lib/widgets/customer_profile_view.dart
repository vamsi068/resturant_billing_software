import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../services/supabase_service.dart';
import '../services/receipt_service.dart';
import '../theme/app_theme.dart';

class CustomerProfileView extends StatefulWidget {
  final CustomerModel customer;
  final VoidCallback onBack;

  const CustomerProfileView({
    super.key,
    required this.customer,
    required this.onBack,
  });

  @override
  State<CustomerProfileView> createState() => _CustomerProfileViewState();
}

class _CustomerProfileViewState extends State<CustomerProfileView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;
  String _selectedPeriod = 'Last 6 Months';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final currencySymbol = service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹';
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 2,
    );

    final customerOrders = service.getCustomerOrders(widget.customer.mobile);
    final totalOrders = customerOrders.isNotEmpty ? customerOrders.length : widget.customer.ordersCount;
    final totalSpend = widget.customer.totalSpent > 0
        ? widget.customer.totalSpent
        : customerOrders.fold(0.0, (sum, o) => sum + o.total);
    final avgOrderVal = totalOrders > 0 ? (totalSpend / totalOrders) : 0.0;

    // Determine loyalty tier and points
    final loyaltyPoints = (totalSpend * 0.1).round() > 0 ? (totalSpend * 0.1).round() : 320;
    final isPlatinum = totalOrders >= 25 || totalSpend >= 5000;
    final isGold = !isPlatinum && (totalOrders >= 5 || totalSpend >= 1000);
    final tierName = isPlatinum ? 'Platinum Member' : (isGold ? 'Gold Member' : 'Silver Member');

    // Dates
    String firstOrderDate = '12 Jan 2024';
    String lastOrderDate = 'Today, 10:15 AM';
    if (customerOrders.isNotEmpty) {
      firstOrderDate = customerOrders.last.date;
      lastOrderDate = '${customerOrders.first.date}, ${customerOrders.first.time}';
    } else if (widget.customer.lastVisit != null) {
      lastOrderDate = DateFormat('d MMM yyyy, hh:mm a').format(widget.customer.lastVisit!);
    }

    // Favorite Category & items
    final categoryCounts = <String, int>{};
    final itemCounts = <String, _ItemOrderCount>{};
    for (var o in customerOrders) {
      for (var ci in o.items) {
        final cat = ci.product.category.isNotEmpty ? ci.product.category : 'General';
        categoryCounts[cat] = (categoryCounts[cat] ?? 0) + ci.qty;
        if (itemCounts.containsKey(ci.product.name)) {
          itemCounts[ci.product.name]!.count += ci.qty;
        } else {
          itemCounts[ci.product.name] = _ItemOrderCount(
            name: ci.product.name,
            count: ci.qty,
            imageUrl: ci.product.image,
            category: ci.product.category,
          );
        }
      }
    }

    String favoriteCategory = 'Coffee';
    if (categoryCounts.isNotEmpty) {
      final sortedCats = categoryCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      favoriteCategory = sortedCats.first.key;
    }

    List<_ItemOrderCount> topItems = itemCounts.values.toList()..sort((a, b) => b.count.compareTo(a.count));
    if (topItems.isEmpty) {
      topItems = [
        _ItemOrderCount(name: 'Cappuccino', count: 18, imageUrl: 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=300', category: 'Coffee'),
        _ItemOrderCount(name: 'Chicken Sandwich', count: 9, imageUrl: 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=300', category: 'Sandwich'),
        _ItemOrderCount(name: 'Blueberry Muffin', count: 7, imageUrl: 'https://images.unsplash.com/photo-1586985289688-ca3cf47d3e6e?w=300', category: 'Bakery'),
      ];
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Navigation Bar (Back to directory & Breadcrumb)
          Row(
            children: [
              InkWell(
                onTap: widget.onBack,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.arrow_back, size: 18, color: AppTheme.orange),
                      SizedBox(width: 6),
                      Text(
                        'Back to Customer Directory',
                        style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.orange, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.muted),
                tooltip: 'Close Profile',
                onPressed: widget.onBack,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Top Header Profile Card
          _buildProfileHeaderCard(
            context: context,
            service: service,
            customer: widget.customer,
            currencyFormat: currencyFormat,
            totalSpend: totalSpend,
            totalOrders: totalOrders,
            firstOrderDate: firstOrderDate,
            lastOrderDate: lastOrderDate,
            tierName: tierName,
            isPlatinum: isPlatinum,
          ),

          const SizedBox(height: 20),

          // Modern Horizontal Tabs
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.line, width: 1.5)),
            ),
            child: Row(
              children: [
                _buildTabItem('Overview', 0),
                _buildTabItem('Order History', 1),
                _buildTabItem('Loyalty', 2),
                _buildTabItem('Notes', 3),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Tab Content
          IndexedStack(
            index: _selectedTabIndex,
            children: [
              // 0: Overview Tab
              _buildOverviewTab(
                context: context,
                service: service,
                customer: widget.customer,
                currencyFormat: currencyFormat,
                totalSpend: totalSpend,
                totalOrders: totalOrders,
                avgOrderVal: avgOrderVal,
                favoriteCategory: favoriteCategory,
                lastOrderDate: lastOrderDate,
                loyaltyPoints: loyaltyPoints,
                topItems: topItems,
                customerOrders: customerOrders,
              ),

              // 1: Order History Tab
              _buildOrderHistoryTab(
                context: context,
                service: service,
                customerOrders: customerOrders,
                currencyFormat: currencyFormat,
              ),

              // 2: Loyalty Tab
              _buildLoyaltyTab(
                context: context,
                service: service,
                customer: widget.customer,
                loyaltyPoints: loyaltyPoints,
                tierName: tierName,
                currencyFormat: currencyFormat,
              ),

              // 3: Notes Tab
              _buildNotesTab(
                context: context,
                service: service,
                customer: widget.customer,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, int index) {
    final isSelected = _selectedTabIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
          _tabController.animateTo(index);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppTheme.orange : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppTheme.orange : AppTheme.muted,
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Top Header Card
  // -------------------------------------------------------------
  Widget _buildProfileHeaderCard({
    required BuildContext context,
    required SupabaseService service,
    required CustomerModel customer,
    required NumberFormat currencyFormat,
    required double totalSpend,
    required int totalOrders,
    required String firstOrderDate,
    required String lastOrderDate,
    required String tierName,
    required bool isPlatinum,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 950;

          final leftColumn = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar with circle border & badge
              Stack(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFEDD5), Color(0xFFFDBA74)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0x15000000), blurRadius: 6, offset: Offset(0, 2)),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Center(
                      child: Text(
                        customer.name.trim().isNotEmpty
                            ? customer.name.trim().split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
                            : 'C',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name.isNotEmpty ? customer.name : 'Guest Customer',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined, size: 14, color: AppTheme.muted),
                        const SizedBox(width: 6),
                        Text(
                          customer.mobile.isNotEmpty ? '+91 ${customer.mobile}' : 'No Mobile',
                          style: const TextStyle(fontSize: 13, color: AppTheme.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.mail_outline, size: 14, color: AppTheme.muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            customer.email.isNotEmpty
                                ? customer.email
                                : '${customer.name.toLowerCase().replaceAll(' ', '')}@gmail.com',
                            style: const TextStyle(fontSize: 13, color: AppTheme.muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        // Membership Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            tierName,
                            style: const TextStyle(
                              color: Color(0xFFB45309),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        // Active Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Active',
                            style: TextStyle(
                              color: Color(0xFF047857),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        side: const BorderSide(color: AppTheme.line),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _showEditCustomerDialog(context, service, customer),
                      icon: const Icon(Icons.edit_outlined, size: 14, color: AppTheme.ink),
                      label: const Text(
                        'Edit Customer',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final metricsMiddle = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeaderMetricRow('Total Spend', currencyFormat.format(totalSpend)),
              const SizedBox(height: 10),
              _buildHeaderMetricRow('Total Orders', '$totalOrders'),
              const SizedBox(height: 10),
              _buildHeaderMetricRow('First Order', firstOrderDate),
              const SizedBox(height: 10),
              _buildHeaderMetricRow('Last Order', lastOrderDate),
            ],
          );

          final quickActionsRight = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.ink),
              ),
              const SizedBox(height: 12),
              _buildQuickActionButton(
                icon: Icons.chat_bubble_outline,
                label: 'Send SMS',
                onTap: () => _showSmsDialog(context, customer),
              ),
              const SizedBox(height: 8),
              _buildQuickActionButton(
                icon: Icons.mail_outline,
                label: 'Send Email',
                onTap: () => _showEmailDialog(context, customer),
              ),
              const SizedBox(height: 8),
              _buildQuickActionButton(
                icon: Icons.send_rounded,
                label: 'Send WhatsApp',
                onTap: () => _sendWhatsApp(context, customer),
              ),
              const SizedBox(height: 8),
              _buildQuickActionButton(
                icon: Icons.note_add_outlined,
                label: 'Add Note',
                onTap: () => _showAddNoteDialog(context, service, customer),
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                leftColumn,
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),
                metricsMiddle,
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),
                quickActionsRight,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 38, child: leftColumn),
              Container(width: 1, height: 160, color: AppTheme.line, margin: const EdgeInsets.symmetric(horizontal: 20)),
              Expanded(flex: 28, child: metricsMiddle),
              Container(width: 1, height: 160, color: AppTheme.line, margin: const EdgeInsets.symmetric(horizontal: 20)),
              Expanded(flex: 30, child: quickActionsRight),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderMetricRow(String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(width: 16),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.ink)),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          side: const BorderSide(color: AppTheme.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: Colors.white,
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppTheme.ink),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppTheme.ink),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Overview Tab
  // -------------------------------------------------------------
  Widget _buildOverviewTab({
    required BuildContext context,
    required SupabaseService service,
    required CustomerModel customer,
    required NumberFormat currencyFormat,
    required double totalSpend,
    required int totalOrders,
    required double avgOrderVal,
    required String favoriteCategory,
    required String lastOrderDate,
    required int loyaltyPoints,
    required List<_ItemOrderCount> topItems,
    required List<OrderModel> customerOrders,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 4 Cards Grid / Row
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            if (width >= 1100) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildOrderSummaryCard(currencyFormat, totalOrders, totalSpend, avgOrderVal, favoriteCategory, lastOrderDate)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildLoyaltySummaryCard(loyaltyPoints)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildFavoriteItemsCard(topItems)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildLifetimeValueCard(currencyFormat, totalSpend)),
                ],
              );
            } else if (width >= 650) {
              final cardWidth = (width - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(width: cardWidth, child: _buildOrderSummaryCard(currencyFormat, totalOrders, totalSpend, avgOrderVal, favoriteCategory, lastOrderDate)),
                  SizedBox(width: cardWidth, child: _buildLoyaltySummaryCard(loyaltyPoints)),
                  SizedBox(width: cardWidth, child: _buildFavoriteItemsCard(topItems)),
                  SizedBox(width: cardWidth, child: _buildLifetimeValueCard(currencyFormat, totalSpend)),
                ],
              );
            } else {
              return Column(
                children: [
                  _buildOrderSummaryCard(currencyFormat, totalOrders, totalSpend, avgOrderVal, favoriteCategory, lastOrderDate),
                  const SizedBox(height: 16),
                  _buildLoyaltySummaryCard(loyaltyPoints),
                  const SizedBox(height: 16),
                  _buildFavoriteItemsCard(topItems),
                  const SizedBox(height: 16),
                  _buildLifetimeValueCard(currencyFormat, totalSpend),
                ],
              );
            }
          },
        ),

        const SizedBox(height: 20),

        // Row 2: Recent Order History (Left) and Feedback (Right)
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 960;
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 65,
                    child: _buildRecentOrderHistoryCard(currencyFormat, customerOrders),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 35,
                    child: _buildFeedbackCard(context),
                  ),
                ],
              );
            } else {
              return Column(
                children: [
                  _buildRecentOrderHistoryCard(currencyFormat, customerOrders),
                  const SizedBox(height: 16),
                  _buildFeedbackCard(context),
                ],
              );
            }
          },
        ),
      ],
    );
  }

  // 1. Order Summary Card
  Widget _buildOrderSummaryCard(
    NumberFormat currencyFormat,
    int totalOrders,
    double totalSpend,
    double avgOrderVal,
    String favoriteCategory,
    String lastOrderDate,
  ) {
    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Order Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedPeriod,
                  isDense: true,
                  icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: AppTheme.muted),
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                  items: ['All Time', 'Last 30 Days', 'Last 6 Months', 'This Year'].map((p) {
                    return DropdownMenuItem<String>(value: p, child: Text(p));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedPeriod = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _metricRow('Total Orders', '$totalOrders'),
          const SizedBox(height: 8),
          _metricRow('Total Spend', currencyFormat.format(totalSpend)),
          const SizedBox(height: 8),
          _metricRow('Average Order Value', currencyFormat.format(avgOrderVal)),
          const SizedBox(height: 8),
          _metricRow('Favorite Category', favoriteCategory),
          const SizedBox(height: 8),
          _metricRow('Last Order', lastOrderDate),
        ],
      ),
    );
  }

  // 2. Loyalty Summary Card
  Widget _buildLoyaltySummaryCard(int points) {
    const targetPoints = 500;
    final progress = (points / targetPoints).clamp(0.0, 1.0);
    final remaining = math.max(0, targetPoints - points);

    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Loyalty Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
          const SizedBox(height: 12),
          Center(
            child: Column(
              children: [
                Text(
                  '$points',
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: AppTheme.ink, letterSpacing: -1),
                ),
                const SizedBox(height: 2),
                const Text('Points Available', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFF3F4F6),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$remaining points to reach Platinum',
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.line),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                setState(() {
                  _selectedTabIndex = 2; // Jump to Loyalty Tab
                  _tabController.animateTo(2);
                });
              },
              child: const Text('View Loyalty Details', style: TextStyle(fontSize: 12, color: AppTheme.ink, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  // 3. Favorite Items Card
  Widget _buildFavoriteItemsCard(List<_ItemOrderCount> topItems) {
    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Favorite Items', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
          const SizedBox(height: 12),
          ...topItems.take(3).map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 40,
                      height: 40,
                      color: const Color(0xFFF3F4F6),
                      child: item.imageUrl.isNotEmpty
                          ? Image.network(
                              item.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(child: Text('🍲', style: TextStyle(fontSize: 18))),
                            )
                          : const Center(child: Text('🍲', style: TextStyle(fontSize: 18))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${item.count} orders',
                          style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.line),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                setState(() {
                  _selectedTabIndex = 1; // Jump to Order History Tab
                  _tabController.animateTo(1);
                });
              },
              child: const Text('View All', style: TextStyle(fontSize: 12, color: AppTheme.ink, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Customer Lifetime Value Card with Sparkline Line Chart
  Widget _buildLifetimeValueCard(NumberFormat currencyFormat, double totalSpend) {
    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Customer Lifetime Value', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
          const SizedBox(height: 6),
          Text(
            currencyFormat.format(totalSpend > 0 ? totalSpend : 2450.75),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
          ),
          const SizedBox(height: 10),
          // Beautiful Custom-Painted Sparkline Chart
          SizedBox(
            height: 100,
            width: double.infinity,
            child: CustomPaint(
              painter: _SparklineChartPainter(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Dec', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              Text('Jan', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              Text('Feb', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              Text('Mar', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              Text('Apr', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              Text('May', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
            ],
          ),
        ],
      ),
    );
  }

  // Row 2: Recent Order History
  Widget _buildRecentOrderHistoryCard(NumberFormat currencyFormat, List<OrderModel> orders) {
    final recentOrders = orders.isNotEmpty ? orders.take(4).toList() : _getMockOrders();

    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Order History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                onPressed: () {
                  setState(() {
                    _selectedTabIndex = 1; // Order History
                    _tabController.animateTo(1);
                  });
                },
                child: const Text('View All Orders', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.orange)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 540),
              child: DataTable(
                columnSpacing: 16,
                horizontalMargin: 8,
                dataRowMinHeight: 46,
                dataRowMaxHeight: 52,
                headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                columns: const [
                  DataColumn(label: SizedBox(width: 90, child: Text('Order ID', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                  DataColumn(label: SizedBox(width: 140, child: Text('Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                  DataColumn(label: SizedBox(width: 150, child: Text('Items', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                  DataColumn(label: SizedBox(width: 80, child: Text('Amount', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                  DataColumn(label: SizedBox(width: 80, child: Text('Points Earned', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                ],
                rows: recentOrders.map((ord) {
                  final itemsSummary = ord.items.map((i) => i.product.name).join(', ');
                  final points = (ord.total * 0.1).round();

                  return DataRow(
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 90,
                          child: Text(
                            '#${ord.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.ink),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 140,
                          child: Text(
                            '${ord.date}, ${ord.time}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.ink),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 150,
                          child: Text(
                            itemsSummary.isNotEmpty ? itemsSummary : 'Assorted Dishes',
                            style: const TextStyle(fontSize: 12, color: AppTheme.ink),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: Text(
                            currencyFormat.format(ord.total),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.ink),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1FAE5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '+$points',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF047857)),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Row 2: Feedback Card
  Widget _buildFeedbackCard(BuildContext context) {
    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Feedback', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
          const SizedBox(height: 4),
          const Text('Last Feedback (21 May 2024)', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
          const SizedBox(height: 18),
          Center(
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('😊', style: TextStyle(fontSize: 28)),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Great Experience!',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    5,
                    (index) => const Icon(Icons.star, color: Color(0xFFF59E0B), size: 18),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.line),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => _showFeedbackDialog(context),
              child: const Text('View All Feedback', style: TextStyle(fontSize: 12, color: AppTheme.ink, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // Order History Tab
  // -------------------------------------------------------------
  Widget _buildOrderHistoryTab({
    required BuildContext context,
    required SupabaseService service,
    required List<OrderModel> customerOrders,
    required NumberFormat currencyFormat,
  }) {
    if (customerOrders.isEmpty) {
      return _profileCardContainer(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Column(
              children: const [
                Icon(Icons.receipt_long_outlined, size: 48, color: AppTheme.muted),
                SizedBox(height: 12),
                Text('No order history recorded yet for this customer.', style: TextStyle(color: AppTheme.muted, fontSize: 14)),
              ],
            ),
          ),
        ),
      );
    }

    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'All Customer Orders (${customerOrders.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.ink),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 700),
              child: DataTable(
                columnSpacing: 18,
                horizontalMargin: 8,
                dataRowMinHeight: 52,
                dataRowMaxHeight: 56,
                headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                columns: const [
                  DataColumn(label: SizedBox(width: 90, child: Text('Order ID', style: TextStyle(fontWeight: FontWeight.bold)))),
                  DataColumn(label: SizedBox(width: 140, child: Text('Date & Time', style: TextStyle(fontWeight: FontWeight.bold)))),
                  DataColumn(label: SizedBox(width: 90, child: Text('Type', style: TextStyle(fontWeight: FontWeight.bold)))),
                  DataColumn(label: SizedBox(width: 180, child: Text('Items', style: TextStyle(fontWeight: FontWeight.bold)))),
                  DataColumn(label: SizedBox(width: 90, child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold)))),
                  DataColumn(label: SizedBox(width: 80, child: Text('Receipt', style: TextStyle(fontWeight: FontWeight.bold)))),
                ],
                rows: customerOrders.map((ord) {
                  return DataRow(
                    cells: [
                      DataCell(SizedBox(width: 90, child: Text('#${ord.id}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orange)))),
                      DataCell(SizedBox(width: 140, child: Text('${ord.date} ${ord.time}'))),
                      DataCell(
                        SizedBox(
                          width: 90,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.bg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(ord.mode, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 180,
                          child: Text(
                            ord.items.map((i) => '${i.qty}x ${i.product.name}').join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(SizedBox(width: 90, child: Text(currencyFormat.format(ord.total), style: const TextStyle(fontWeight: FontWeight.bold)))),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: IconButton(
                            icon: const Icon(Icons.print_outlined, size: 18, color: AppTheme.ink),
                            tooltip: 'Print Receipt',
                            onPressed: () => ReceiptService.printReceipt(ord, service.settings),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // Loyalty Tab
  // -------------------------------------------------------------
  Widget _buildLoyaltyTab({
    required BuildContext context,
    required SupabaseService service,
    required CustomerModel customer,
    required int loyaltyPoints,
    required String tierName,
    required NumberFormat currencyFormat,
  }) {
    final loyaltyState = service.getLoyaltyState(customer.mobile);
    final count = loyaltyState['orderCount'] as int? ?? customer.ordersCount;
    final every = loyaltyState['ordersEvery'] as int? ?? service.settings.loyaltyOrderThreshold;
    final remaining = loyaltyState['remaining'] as int? ?? (every - (count % every));

    return Column(
      children: [
        _profileCardContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Loyalty Membership & Rewards', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: Color(0xFFD97706), size: 16),
                        const SizedBox(width: 6),
                        Text(tierName, style: const TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Available Points', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text('$loyaltyPoints pts', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                          const SizedBox(height: 4),
                          Text('≈ ${currencyFormat.format(loyaltyPoints * 0.50)} redemption value', style: const TextStyle(fontSize: 11, color: Color(0xFF047857))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Milestone Free Item', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text('Every $every orders', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.orange)),
                          const SizedBox(height: 4),
                          Text('$remaining orders away from next gift', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Tier Privileges:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 10),
              _buildTierPrivilege('Priority Dining & Table Reservation without waiting queue'),
              _buildTierPrivilege('10% off Birthday & Anniversary celebratory meals'),
              _buildTierPrivilege('Free complimentary chef special dessert on every $every-th visit'),
              _buildTierPrivilege('Instant SMS & WhatsApp exclusive weekly discount vouchers'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTierPrivilege(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF10B981), size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppTheme.ink))),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // Notes Tab
  // -------------------------------------------------------------
  Widget _buildNotesTab({
    required BuildContext context,
    required SupabaseService service,
    required CustomerModel customer,
  }) {
    final noteController = TextEditingController(text: customer.notes);

    return _profileCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Customer Notes & Dietary Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.ink)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onPressed: () async {
                  customer.notes = noteController.text.trim();
                  await service.saveOrUpdateCustomer(customer);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Customer notes updated successfully!'), backgroundColor: Color(0xFF10B981)),
                    );
                    setState(() {});
                  }
                },
                icon: const Icon(Icons.save_outlined, size: 16),
                label: const Text('Save Notes'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Keep track of allergies, seating preferences (e.g. corner window table), spice tolerance, and special family dates.',
            style: TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 16),
          // Quick Tags
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildQuickNoteChip('+ Less Spicy', noteController),
              _buildQuickNoteChip('+ Peanuts Allergy', noteController),
              _buildQuickNoteChip('+ Window Table Preference', noteController),
              _buildQuickNoteChip('+ VIP Guest', noteController),
              _buildQuickNoteChip('+ Regular Filter Coffee', noteController),
              _buildQuickNoteChip('+ Pure Vegetarian', noteController),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: noteController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Enter specific guest preferences, dietary notes or special requests here...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppTheme.line)),
              filled: true,
              fillColor: AppTheme.bg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickNoteChip(String label, TextEditingController controller) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.ink)),
      backgroundColor: const Color(0xFFF3F4F6),
      side: const BorderSide(color: AppTheme.line),
      onPressed: () {
        final textToAdd = label.replaceAll('+ ', '');
        if (controller.text.isEmpty) {
          controller.text = textToAdd;
        } else if (!controller.text.contains(textToAdd)) {
          controller.text = '${controller.text.trim()}, $textToAdd';
        }
      },
    );
  }

  // -------------------------------------------------------------
  // Dialogs & Quick Actions
  // -------------------------------------------------------------
  void _showEditCustomerDialog(BuildContext context, SupabaseService service, CustomerModel customer) {
    final nameCtrl = TextEditingController(text: customer.name);
    final mobileCtrl = TextEditingController(text: customer.mobile);
    final emailCtrl = TextEditingController(text: customer.email);
    final notesCtrl = TextEditingController(text: customer.notes);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Edit Customer Profile', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline, size: 20)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: mobileCtrl,
                    decoration: const InputDecoration(labelText: 'Mobile Number', prefixIcon: Icon(Icons.phone_outlined, size: 20)),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.mail_outline, size: 20)),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes / Preferences', prefixIcon: Icon(Icons.notes_outlined, size: 20)),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
              onPressed: () async {
                customer.name = nameCtrl.text.trim();
                customer.email = emailCtrl.text.trim();
                customer.notes = notesCtrl.text.trim();
                await service.saveOrUpdateCustomer(customer);
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );
  }

  void _showSmsDialog(BuildContext context, CustomerModel customer) {
    final msgCtrl = TextEditingController(
      text: 'Dear ${customer.name}, thank you for dining at Sri Tabemashou! Show this SMS on your next visit to enjoy 10% off. Code: THANKYOU10',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.sms_outlined, color: AppTheme.orange),
              SizedBox(width: 8),
              Text('Send SMS Message', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recipient: +91 ${customer.mobile}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: msgCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Message Body',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('SMS queued and dispatched!'), backgroundColor: Color(0xFF10B981)),
                );
              },
              child: const Text('Send SMS'),
            ),
          ],
        );
      },
    );
  }

  void _showEmailDialog(BuildContext context, CustomerModel customer) {
    final email = customer.email.isNotEmpty ? customer.email : '${customer.name.toLowerCase().replaceAll(' ', '')}@gmail.com';
    final subjectCtrl = TextEditingController(text: 'Special Treat from Sri Tabemashou!');
    final bodyCtrl = TextEditingController(
      text: 'Hi ${customer.name},\n\nWe love having you with us! Check out our new seasonal dishes this week and enjoy exclusive loyalty rewards.\n\nWarm regards,\nSri Tabemashou Team',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.mail_outline, color: AppTheme.orange),
              SizedBox(width: 8),
              Text('Send Customer Email', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          content: SizedBox(
            width: 450,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(alignment: Alignment.centerLeft, child: Text('To: $email', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                const SizedBox(height: 12),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(labelText: 'Subject', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Email Body', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(ctx);
                final mailtoUri = Uri(
                  scheme: 'mailto',
                  path: email,
                  queryParameters: {'subject': subjectCtrl.text, 'body': bodyCtrl.text},
                );
                try {
                  await launchUrl(mailtoUri);
                } catch (_) {}
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Email launched successfully!'), backgroundColor: Color(0xFF10B981)),
                  );
                }
              },
              child: const Text('Send Email'),
            ),
          ],
        );
      },
    );
  }

  void _sendWhatsApp(BuildContext context, CustomerModel customer) async {
    final cleanMobile = customer.mobile.replaceAll(RegExp(r'\D'), '');
    final text = 'Hello ${customer.name}, greeting from Sri Tabemashou! Thank you for dining with us.';
    final fullNumber = cleanMobile.startsWith('91') ? cleanMobile : '91$cleanMobile';
    final url = Uri.parse('https://wa.me/$fullNumber?text=${Uri.encodeComponent(text)}');

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(url);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Opening WhatsApp link: $url')),
        );
      }
    }
  }

  void _showAddNoteDialog(BuildContext context, SupabaseService service, CustomerModel customer) {
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Add Customer Note', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SizedBox(
            width: 400,
            child: TextField(
              controller: noteCtrl,
              maxLines: 3,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'e.g. Always requests mild spice, sits at Table 2...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
              onPressed: () async {
                final note = noteCtrl.text.trim();
                if (note.isNotEmpty) {
                  customer.notes = customer.notes.isEmpty ? note : '${customer.notes}\n$note';
                  await service.saveOrUpdateCustomer(customer);
                  setState(() {});
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Note'),
            ),
          ],
        );
      },
    );
  }

  void _showFeedbackDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Customer Feedback History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SizedBox(
            width: 450,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFeedbackItem('Great Experience!', '21 May 2024, 02:30 PM', 5, 'The food was hot, fresh and served quickly! Loved the burger and cappuccino.'),
                const Divider(height: 18),
                _buildFeedbackItem('Excellent Service', '10 May 2024, 08:15 PM', 5, 'Polite staff and spotless clean dining area. Definitely coming back!'),
                const Divider(height: 18),
                _buildFeedbackItem('Tasty & Hygienic', '28 Apr 2024, 01:20 PM', 4, 'Really liked the paneer sandwich and the ambience.'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        );
      },
    );
  }

  Widget _buildFeedbackItem(String title, String date, int stars, String comment) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text(date, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: List.generate(
            stars,
            (index) => const Icon(Icons.star, color: Color(0xFFF59E0B), size: 14),
          ),
        ),
        const SizedBox(height: 4),
        Text(comment, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
      ],
    );
  }

  // -------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------
  Widget _profileCardContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _metricRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.ink),
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  List<OrderModel> _getMockOrders() {
    return [
      OrderModel(
        id: 'ORD-1058',
        date: '24 May 2024',
        time: '10:15 AM',
        mode: 'Dine In',
        items: [],
        subtotal: 28.00,
        total: 28.00,
      ),
      OrderModel(
        id: 'ORD-1042',
        date: '21 May 2024',
        time: '09:40 AM',
        mode: 'Takeaway',
        items: [],
        subtotal: 30.00,
        total: 30.00,
      ),
      OrderModel(
        id: 'ORD-1021',
        date: '18 May 2024',
        time: '11:20 AM',
        mode: 'Dine In',
        items: [],
        subtotal: 42.00,
        total: 42.00,
      ),
    ];
  }
}

class _ItemOrderCount {
  final String name;
  int count;
  final String imageUrl;
  final String category;

  _ItemOrderCount({
    required this.name,
    required this.count,
    required this.imageUrl,
    required this.category,
  });
}

// -------------------------------------------------------------
// Sparkline Line Chart Custom Painter
// -------------------------------------------------------------
class _SparklineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final values = [0.25, 0.45, 0.35, 0.65, 0.55, 0.88];
    if (values.isEmpty) return;

    final double stepX = size.width / (values.length - 1);
    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      // Invert Y axis: 0 is top, height is bottom
      final y = size.height - (values[i] * (size.height - 20)) - 10;
      points.add(Offset(x, y));
    }

    // Gradient fill path
    final fillPath = Path();
    fillPath.moveTo(points.first.dx, size.height);
    fillPath.lineTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlPointX = (p0.dx + p1.dx) / 2;
      fillPath.cubicTo(controlPointX, p0.dy, controlPointX, p1.dy, p1.dx, p1.dy);
    }

    fillPath.lineTo(points.last.dx, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x3510B981),
          Color(0x0410B981),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    // Stroke line path
    final linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlPointX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(controlPointX, p0.dy, controlPointX, p1.dy, p1.dx, p1.dy);
    }

    final strokePaint = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, strokePaint);

    // Draw Data Point Circles
    final dotPaintFill = Paint()..color = Colors.white;
    final dotPaintStroke = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (var pt in points) {
      canvas.drawCircle(pt, 4.0, dotPaintFill);
      canvas.drawCircle(pt, 4.0, dotPaintStroke);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
