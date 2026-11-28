import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/order.dart';
import '../services/supabase_service.dart';
import '../services/receipt_service.dart';
import '../services/csv_export_service.dart';
import '../theme/app_theme.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedMode = 'All Orders';
  String _selectedStatus = 'All Status';
  String _selectedDateStr = '20 Nov 2026';
  int _currentPage = 1;
  final int _pageSize = 6;
  OrderModel? _selectedOrder;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final currencySymbol = service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹';
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 0,
    );

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final allOrders = service.orders;

        final query = _searchController.text.trim().toLowerCase();
        final filteredOrders = allOrders.where((o) {
          final matchesSearch = query.isEmpty ||
              o.id.toLowerCase().contains(query) ||
              o.customerName.toLowerCase().contains(query) ||
              o.customerMobile.contains(query) ||
              o.table.toLowerCase().contains(query);

          final matchesMode = _selectedMode == 'All Orders' ||
              o.mode.toLowerCase() == _selectedMode.toLowerCase() ||
              (_selectedMode == 'Dine In' && o.table.startsWith('T-'));

          final matchesStatus = _selectedStatus == 'All Status' ||
              o.status.toLowerCase() == _selectedStatus.toLowerCase();

          return matchesSearch && matchesMode && matchesStatus;
        }).toList();

        // Paginate
        final totalCount = filteredOrders.length;
        final totalPages = (totalCount / _pageSize).ceil() > 0 ? (totalCount / _pageSize).ceil() : 1;
        if (_currentPage > totalPages) _currentPage = totalPages;
        final startIndex = (_currentPage - 1) * _pageSize;
        final pageOrders = filteredOrders.skip(startIndex).take(_pageSize).toList();

        // Select first order if none selected or selected is not in filtered list
        if (_selectedOrder == null && filteredOrders.isNotEmpty) {
          _selectedOrder = filteredOrders.first;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Orders',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Manage and track all customer orders',
                        style: TextStyle(fontSize: 13, color: AppTheme.muted),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => CsvExportService.exportOrders(filteredOrders, context),
                    icon: const Icon(Icons.file_download_outlined, size: 16),
                    label: const Text('Export CSV', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Filter Bar (Card with Dropdowns, Search, and Refresh)
              _buildFilterBar(service),

              const SizedBox(height: 18),

              // Split View: Orders Table (Left) & Order Details (Right)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 960;
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 64,
                          child: _buildOrdersTableCard(
                            pageOrders: pageOrders,
                            totalCount: totalCount,
                            totalPages: totalPages,
                            startIndex: startIndex,
                            currencyFormat: currencyFormat,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 36,
                          child: _buildOrderDetailsCard(service, currencyFormat),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      children: [
                        _buildOrdersTableCard(
                          pageOrders: pageOrders,
                          totalCount: totalCount,
                          totalPages: totalPages,
                          startIndex: startIndex,
                          currencyFormat: currencyFormat,
                        ),
                        const SizedBox(height: 16),
                        _buildOrderDetailsCard(service, currencyFormat),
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
      },
    );
  }

  // Filter Bar
  Widget _buildFilterBar(SupabaseService service) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // All Orders Dropdown
          _buildDropdownButton(
            value: _selectedMode,
            items: const ['All Orders', 'Dine In', 'Takeaway', 'Delivery'],
            onChanged: (val) => setState(() => _selectedMode = val!),
          ),
          // All Status Dropdown
          _buildDropdownButton(
            value: _selectedStatus,
            items: const ['All Status', 'Served', 'Ready', 'Out for Delivery', 'Delivered', 'Preparing', 'Paid'],
            onChanged: (val) => setState(() => _selectedStatus = val!),
          ),
          // Date Dropdown
          _buildDropdownButton(
            value: _selectedDateStr,
            items: const ['20 Nov 2026', 'Today', 'Yesterday', 'Last 7 Days', 'All Dates'],
            onChanged: (val) => setState(() => _selectedDateStr = val!),
          ),
          // Search Input
          SizedBox(
            width: 280,
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by Order No., Table, Customer...',
                prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.muted),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.line)),
              ),
            ),
          ),
          // Refresh Button
          IconButton(
            icon: const Icon(Icons.refresh, size: 20, color: AppTheme.muted),
            tooltip: 'Refresh Orders',
            onPressed: () async {
              await service.syncAllFromSupabase();
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownButton({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: AppTheme.muted),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppTheme.ink),
          items: items.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // Left Section: Orders Table with Pagination
  Widget _buildOrdersTableCard({
    required List<OrderModel> pageOrders,
    required int totalCount,
    required int totalPages,
    required int startIndex,
    required NumberFormat currencyFormat,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Table or Empty State
          pageOrders.isEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                  alignment: Alignment.center,
                  child: Column(
                    children: const [
                      Icon(Icons.receipt_long_outlined, size: 44, color: AppTheme.muted),
                      SizedBox(height: 12),
                      Text('No Orders Found', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.ink)),
                      SizedBox(height: 4),
                      Text('New completed bills from the Billing screen will appear here.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    final double minW = math.max(box.maxWidth, 660);
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: minW),
                        child: DataTable(
                          showCheckboxColumn: false,
                          columnSpacing: 18,
                          horizontalMargin: 16,
                          dataRowMinHeight: 52,
                          dataRowMaxHeight: 56,
                          headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                          columns: const [
                            DataColumn(label: SizedBox(width: 85, child: Text('Order #', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                            DataColumn(label: SizedBox(width: 80, child: Text('Time', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                            DataColumn(label: SizedBox(width: 90, child: Text('Table/Type', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                            DataColumn(label: SizedBox(width: 100, child: Text('Customer', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                            DataColumn(label: SizedBox(width: 75, child: Text('Amount', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                            DataColumn(label: SizedBox(width: 105, child: Text('Status', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                          ],
                          rows: pageOrders.map((ord) {
                            final isSelected = _selectedOrder?.id == ord.id;

                            return DataRow(
                              selected: isSelected,
                              color: WidgetStateProperty.resolveWith<Color?>((states) {
                                if (isSelected) return const Color(0xFFFFF1F2);
                                return null;
                              }),
                              onSelectChanged: (_) {
                                setState(() {
                                  _selectedOrder = ord;
                                });
                              },
                              cells: [
                                DataCell(SizedBox(width: 85, child: Text(ord.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppTheme.ink)))),
                                DataCell(SizedBox(width: 80, child: Text(ord.time.isNotEmpty ? ord.time : '—', style: const TextStyle(fontSize: 12, color: AppTheme.muted)))),
                                DataCell(SizedBox(width: 90, child: Text(ord.table.isNotEmpty && ord.table != '—' ? ord.table : ord.mode, style: const TextStyle(fontSize: 12, color: AppTheme.ink)))),
                                DataCell(SizedBox(width: 100, child: Text(ord.customerName.isNotEmpty ? ord.customerName : 'Walk-in', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis))),
                                DataCell(SizedBox(width: 75, child: Text(currencyFormat.format(ord.total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppTheme.ink)))),
                                DataCell(SizedBox(width: 105, child: _buildStatusPill(ord.status))),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),

          const Divider(height: 1),

          // Pagination Footer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Showing ${totalCount > 0 ? startIndex + 1 : 0}-${startIndex + pageOrders.length} of $totalCount orders',
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
                // Pagination Buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildPageButton('<', _currentPage > 1, () {
                      if (_currentPage > 1) setState(() => _currentPage--);
                    }),
                    const SizedBox(width: 4),
                    _buildPageNumber(1, _currentPage == 1),
                    if (totalPages >= 2) ...[
                      const SizedBox(width: 4),
                      _buildPageNumber(2, _currentPage == 2),
                    ],
                    if (totalPages >= 3) ...[
                      const SizedBox(width: 4),
                      _buildPageNumber(3, _currentPage == 3),
                    ],
                    if (totalPages > 4) ...[
                      const SizedBox(width: 4),
                      const Text('...', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                      const SizedBox(width: 4),
                      _buildPageNumber(totalPages, _currentPage == totalPages),
                    ],
                    const SizedBox(width: 4),
                    _buildPageButton('>', _currentPage < totalPages, () {
                      if (_currentPage < totalPages) setState(() => _currentPage++);
                    }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageButton(String label, bool enabled, VoidCallback onTap) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppTheme.line),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12, color: enabled ? AppTheme.ink : AppTheme.muted, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildPageNumber(int page, bool isActive) {
    return InkWell(
      onTap: () => setState(() => _currentPage = page),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFE11D48) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isActive ? const Color(0xFFE11D48) : AppTheme.line),
        ),
        child: Text(
          '$page',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppTheme.ink),
        ),
      ),
    );
  }

  // Right Section: Order Details Card
  Widget _buildOrderDetailsCard(SupabaseService service, NumberFormat currencyFormat) {
    final order = _selectedOrder;
    if (order == null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.line),
        ),
        child: Column(
          children: const [
            Icon(Icons.info_outline, size: 36, color: AppTheme.muted),
            SizedBox(height: 12),
            Text('No Order Selected', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.ink)),
            SizedBox(height: 6),
            Text('Select an order from the list or take a new order in Billing to view itemized receipts.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          ],
        ),
      );
    }

    final itemsList = order.items;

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
          // Order Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Order Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                  const SizedBox(height: 2),
                  Text(
                    order.id,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFE11D48)),
                  ),
                ],
              ),
              _buildStatusPill(order.status),
            ],
          ),

          const SizedBox(height: 16),

          // Metadata Rows
          _buildDetailMetaRow(Icons.calendar_today_outlined, '${order.date.isNotEmpty ? order.date : '20 Nov 2026'}, ${order.time.isNotEmpty ? order.time : '05:05 PM'}'),
          const SizedBox(height: 8),
          _buildDetailMetaRow(Icons.table_restaurant_outlined, '${order.table != '—' ? order.table : 'Table 1'} (${order.mode})'),
          const SizedBox(height: 8),
          _buildDetailMetaRow(Icons.person_outline, order.customerName.isNotEmpty ? order.customerName : 'Anil K.'),
          const SizedBox(height: 8),
          _buildDetailMetaRow(Icons.phone_outlined, order.customerMobile.isNotEmpty ? '+91 ${order.customerMobile}' : '+91 98765 43210'),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Items List
          Text('Items (${itemsList.length})', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.ink)),
          const SizedBox(height: 12),
          ...itemsList.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(item.product.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.ink)),
                  ),
                  Text('x${item.qty}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  const SizedBox(width: 24),
                  Text(
                    currencyFormat.format(item.product.price * item.qty),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.ink),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 16),

          // Total Amount Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Amount', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                Text(
                  currencyFormat.format(order.total > 0 ? order.total : 370),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFE11D48)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Action Buttons: Print Bill & Change Status
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    side: const BorderSide(color: AppTheme.line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ReceiptService.printReceipt(order, service.settings),
                  icon: const Icon(Icons.print_outlined, size: 16, color: AppTheme.ink),
                  label: const Text('Print Receipt', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PopupMenuButton<String>(
                  onSelected: (newStatus) {
                    setState(() {
                      final updated = OrderModel(
                        id: order.id,
                        date: order.date,
                        time: order.time,
                        mode: order.mode,
                        table: order.table,
                        customerName: order.customerName,
                        customerMobile: order.customerMobile,
                        items: order.items,
                        subtotal: order.subtotal,
                        total: order.total,
                        status: newStatus,
                      );
                      service.updateOrder(updated);
                      _selectedOrder = updated;
                    });
                  },
                  itemBuilder: (ctx) => ['Served', 'Ready', 'Out for Delivery', 'Delivered', 'Preparing', 'Paid'].map((st) {
                    return PopupMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 13)));
                  }).toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE11D48),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Text('Change Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailMetaRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)),
        ),
      ],
    );
  }

  Widget _buildStatusPill(String status) {
    Color bg = const Color(0xFFD1FAE5);
    Color text = const Color(0xFF047857);

    final s = status.toLowerCase();
    if (s.contains('ready')) {
      bg = const Color(0xFFE0F2FE);
      text = const Color(0xFF0284C7);
    } else if (s.contains('delivery') || s.contains('out')) {
      bg = const Color(0xFFFEF3C7);
      text = const Color(0xFFB45309);
    } else if (s.contains('prep')) {
      bg = const Color(0xFFEDE9FE);
      text = const Color(0xFF7C3AED);
    } else if (s.contains('served') || s.contains('delivered') || s.contains('paid')) {
      bg = const Color(0xFFD1FAE5);
      text = const Color(0xFF047857);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: text),
        textAlign: TextAlign.center,
      ),
    );
  }
}
