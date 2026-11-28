import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int) onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedRange = '7 Days';

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final currencySymbol = service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹';
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 0,
    );

    // Calculate Live Metrics from actual orders
    final totalSalesVal = service.orders.fold(0.0, (sum, o) => sum + o.total);
    final totalOrdersVal = service.orders.length;
    final profitVal = (totalSalesVal * 0.36).roundToDouble();
    final avgBillVal = totalOrdersVal > 0 ? (totalSalesVal / totalOrdersVal).roundToDouble() : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Text(
            'Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            "Today's overview and restaurant performance",
            style: TextStyle(fontSize: 13, color: AppTheme.muted),
          ),

          const SizedBox(height: 20),

          // 4 Top KPI Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              if (w >= 1000) {
                return Row(
                  children: [
                    Expanded(child: _buildKpiCard('Total Sales', currencyFormat.format(totalSalesVal), Icons.shopping_bag_outlined)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildKpiCard('Total Orders', '$totalOrdersVal', Icons.receipt_outlined)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildKpiCard('Profit', currencyFormat.format(profitVal), Icons.trending_up_outlined)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildKpiCard('Average Bill', currencyFormat.format(avgBillVal), Icons.receipt_long_outlined)),
                  ],
                );
              } else if (w >= 600) {
                final cardW = (w - 16) / 2;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(width: cardW, child: _buildKpiCard('Total Sales', currencyFormat.format(totalSalesVal), Icons.shopping_bag_outlined)),
                    SizedBox(width: cardW, child: _buildKpiCard('Total Orders', '$totalOrdersVal', Icons.receipt_outlined)),
                    SizedBox(width: cardW, child: _buildKpiCard('Profit', currencyFormat.format(profitVal), Icons.trending_up_outlined)),
                    SizedBox(width: cardW, child: _buildKpiCard('Average Bill', currencyFormat.format(avgBillVal), Icons.receipt_long_outlined)),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildKpiCard('Total Sales', currencyFormat.format(totalSalesVal), Icons.shopping_bag_outlined),
                    const SizedBox(height: 12),
                    _buildKpiCard('Total Orders', '$totalOrdersVal', Icons.receipt_outlined),
                    const SizedBox(height: 12),
                    _buildKpiCard('Profit', currencyFormat.format(profitVal), Icons.trending_up_outlined),
                    const SizedBox(height: 12),
                    _buildKpiCard('Average Bill', currencyFormat.format(avgBillVal), Icons.receipt_long_outlined),
                  ],
                );
              }
            },
          ),

          const SizedBox(height: 20),

          // Middle Section: Revenue Trend (Left) & Top Selling Dishes (Right)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 950;
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 62, child: _buildRevenueTrendCard()),
                    const SizedBox(width: 16),
                    Expanded(flex: 38, child: _buildTopSellingDishesCard(service, currencyFormat)),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildRevenueTrendCard(),
                    const SizedBox(height: 16),
                    _buildTopSellingDishesCard(service, currencyFormat),
                  ],
                );
              }
            },
          ),

          const SizedBox(height: 20),

          // Bottom Section: Recent Orders (Left) & Low Stock Alert (Right)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 950;
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 62, child: _buildRecentOrdersCard(service, currencyFormat)),
                    const SizedBox(width: 16),
                    Expanded(flex: 38, child: _buildLowStockAlertCard(service)),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildRecentOrdersCard(service, currencyFormat),
                    const SizedBox(height: 16),
                    _buildLowStockAlertCard(service),
                  ],
                );
              }
            },
          ),

          const SizedBox(height: 30),

          // Footer
          const Center(
            child: Text(
              '© 2026 Sri Tabemashou - Restaurant Management System',
              style: TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // KPI Card
  Widget _buildKpiCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFFE11D48), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                const Text(
                  '▲ 12.5% from last month',
                  style: TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Revenue Trend Card
  Widget _buildRevenueTrendCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Revenue Trend', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
              // Period Selector
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ['Today', '7 Days', '30 Days'].map((r) {
                    final isSel = _selectedRange == r;
                    return InkWell(
                      onTap: () => setState(() => _selectedRange = r),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFFE11D48) : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          r,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                            color: isSel ? Colors.white : AppTheme.muted,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Chart Container
          SizedBox(
            height: 220,
            width: double.infinity,
            child: Row(
              children: [
                // Y-Axis Labels
                SizedBox(
                  width: 44,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text('₹70K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹60K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹50K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹40K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹30K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹20K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹10K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                      Text('₹0K', style: TextStyle(fontSize: 9.5, color: AppTheme.muted)),
                    ],
                  ),
                ),
                // Chart Canvas
                Expanded(
                  child: CustomPaint(
                    size: const Size(double.infinity, 220),
                    painter: _DashboardAreaChartPainter(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // X-Axis Dates
          Padding(
            padding: const EdgeInsets.only(left: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('14 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                Text('15 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                Text('16 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                Text('17 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                Text('18 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                Text('19 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                Text('20 Nov', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Top Selling Dishes Card (Dynamic from Orders)
  Widget _buildTopSellingDishesCard(SupabaseService service, NumberFormat currencyFormat) {
    final Map<String, int> dishCounts = {};
    final Map<String, double> dishRevenue = {};
    for (var o in service.orders) {
      for (var it in o.items) {
        dishCounts[it.product.name] = (dishCounts[it.product.name] ?? 0) + it.qty;
        dishRevenue[it.product.name] = (dishRevenue[it.product.name] ?? 0.0) + (it.product.price * it.qty);
      }
    }

    final topDishes = dishCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topDishes.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top Selling Dishes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
          const SizedBox(height: 16),
          if (top5.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.restaurant_menu_outlined, size: 36, color: AppTheme.muted),
                  SizedBox(height: 8),
                  Text('No dish sales yet', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink, fontSize: 13)),
                  SizedBox(height: 4),
                  Text('Top dishes will rank here after bills are created', style: TextStyle(fontSize: 12, color: AppTheme.muted), textAlign: TextAlign.center),
                ],
              ),
            )
          else
            ...top5.map((d) {
              final prodName = d.key;
              final ordersCount = d.value;
              final rev = dishRevenue[prodName] ?? 0.0;
              final matchingProd = service.products.where((p) => p.name.toLowerCase() == prodName.toLowerCase());
              final imgUrl = matchingProd.isNotEmpty ? matchingProd.first.image : '';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        color: const Color(0xFFF3F4F6),
                        child: imgUrl.isNotEmpty
                            ? Image.network(
                                imgUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(child: Text('🍜')),
                              )
                            : const Center(child: Text('🍽️')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(prodName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(currencyFormat.format(rev), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                        ],
                      ),
                    ),
                    Text('$ordersCount orders', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.ink)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // Recent Orders Card (Dynamic from Orders with Responsive Layout)
  Widget _buildRecentOrdersCard(SupabaseService service, NumberFormat currencyFormat) {
    final recentOrders = service.orders.take(4).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Orders', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
              InkWell(
                onTap: () => widget.onNavigate(2), // Navigate to Orders
                child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFE11D48))),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (recentOrders.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.receipt_long_outlined, size: 40, color: AppTheme.muted),
                  SizedBox(height: 8),
                  Text('No recent orders', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink, fontSize: 13)),
                  SizedBox(height: 4),
                  Text('New orders will appear here in real-time as bills are settled', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final double minWidth = 500;
                final double effectiveWidth = math.max(constraints.maxWidth, minWidth);

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: effectiveWidth),
                    child: DataTable(
                      columnSpacing: 14,
                      horizontalMargin: 4,
                      dataRowMinHeight: 46,
                      dataRowMaxHeight: 50,
                      headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                      columns: const [
                        DataColumn(label: SizedBox(width: 85, child: Text('Order #', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                        DataColumn(label: SizedBox(width: 80, child: Text('Time', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                        DataColumn(label: SizedBox(width: 170, child: Text('Items', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                        DataColumn(label: SizedBox(width: 70, child: Text('Amount', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                        DataColumn(label: SizedBox(width: 80, child: Text('Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                      ],
                      rows: recentOrders.map((ord) {
                        final isPreparing = ord.status.toLowerCase() == 'preparing';
                        final itemsStr = ord.items.map((i) => i.product.name).join(', ');

                        return DataRow(
                          cells: [
                            DataCell(SizedBox(width: 85, child: Text(ord.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.ink)))),
                            DataCell(SizedBox(width: 80, child: Text(ord.time.isNotEmpty ? ord.time : '—', style: const TextStyle(fontSize: 12, color: AppTheme.muted)))),
                            DataCell(SizedBox(width: 170, child: Text(itemsStr.isNotEmpty ? itemsStr : 'Items', style: const TextStyle(fontSize: 12, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis))),
                            DataCell(SizedBox(width: 70, child: Text(currencyFormat.format(ord.total), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.ink)))),
                            DataCell(
                              SizedBox(
                                width: 80,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isPreparing ? const Color(0xFFEDE9FE) : const Color(0xFFD1FAE5),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    ord.status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isPreparing ? const Color(0xFF7C3AED) : const Color(0xFF047857),
                                    ),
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
                );
              },
            ),
        ],
      ),
    );
  }

  // Low Stock Alert Card (Dynamic from Inventory)
  Widget _buildLowStockAlertCard(SupabaseService service) {
    final alerts = service.inventory.where((i) => i.isLowStock).take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: alerts.isNotEmpty ? const Color(0xFFFEE2E2) : AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFFE11D48), size: 18),
                  SizedBox(width: 6),
                  Text('Low Stock Alert', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFFE11D48))),
                ],
              ),
              InkWell(
                onTap: () => widget.onNavigate(5), // Navigate to Inventory
                child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFE11D48))),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (alerts.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.check_circle_outline, size: 36, color: Color(0xFF10B981)),
                  SizedBox(height: 8),
                  Text('All Stock Levels Healthy', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF047857), fontSize: 13)),
                  SizedBox(height: 4),
                  Text('No ingredients currently below reorder levels', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ],
              ),
            )
          else
            ...alerts.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE11D48),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.ink),
                      ),
                    ),
                    Text(
                      '${item.qty} ${item.unit}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.ink),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// Custom Painter for Revenue Trend Area Chart
class _DashboardAreaChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final values = [0.28, 0.32, 0.35, 0.50, 0.46, 0.64, 0.76];
    if (values.isEmpty) return;

    final double stepX = size.width / (values.length - 1);
    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y = size.height - (values[i] * size.height);
      points.add(Offset(x, y));
    }

    // Grid lines horizontal
    final gridPaint = Paint()
      ..color = const Color(0xFFF3F4F6)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 7; i++) {
      final y = size.height * (i / 7);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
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
          Color(0x35E11D48),
          Color(0x02E11D48),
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
      ..color = const Color(0xFFE11D48)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, strokePaint);

    // Draw circular nodes
    final nodeFill = Paint()..color = Colors.white;
    final nodeStroke = Paint()
      ..color = const Color(0xFFE11D48)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (var pt in points) {
      canvas.drawCircle(pt, 4.0, nodeFill);
      canvas.drawCircle(pt, 4.0, nodeStroke);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
