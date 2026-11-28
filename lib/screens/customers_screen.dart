import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import '../services/supabase_service.dart';
import '../services/csv_export_service.dart';
import '../widgets/stat_card.dart';
import '../widgets/customer_profile_view.dart';
import '../theme/app_theme.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController _searchController = TextEditingController();
  CustomerModel? _selectedCustomer;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹',
      decimalDigits: 2,
    );

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        if (_selectedCustomer != null) {
          CustomerModel currentCustomer = _selectedCustomer!;
          final match = service.customers.where((c) => service.normalizeMobile(c.mobile) == service.normalizeMobile(currentCustomer.mobile));
          if (match.isNotEmpty) {
            currentCustomer = match.first;
          }
          return CustomerProfileView(
            customer: currentCustomer,
            onBack: () => setState(() => _selectedCustomer = null),
          );
        }

        final query = _searchController.text.trim().toLowerCase();
        final filteredCustomers = service.customers.where((c) {
          return query.isEmpty || c.name.toLowerCase().contains(query) || c.mobile.contains(query);
        }).toList();

        final repeatCount = service.customers.where((c) => c.ordersCount > 1).length;
        final totalLifetimeRev = service.customers.fold(0.0, (sum, c) => sum + c.totalSpent);
        final totalVisits = service.customers.fold(0, (sum, c) => sum + c.ordersCount);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      const Text('Customer Directory', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                      ElevatedButton.icon(
                        onPressed: () => CsvExportService.exportCustomers(filteredCustomers, context),
                        icon: const Icon(Icons.file_download_outlined, size: 18),
                        label: const Text('Export CSV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text('Customer profiles, visit history, purchase patterns and loyalty rewards.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                ],
              ),

              const SizedBox(height: 20),

              // KPI Stats
              ResponsiveStatGrid(
                cards: [
                  StatCard(title: 'Total Customers', value: '${service.customers.length}'),
                  StatCard(title: 'Repeat Customers', value: '$repeatCount'),
                  StatCard(title: 'Lifetime Revenue', value: currencyFormat.format(totalLifetimeRev)),
                  StatCard(title: 'Total Visits', value: '$totalVisits'),
                ],
              ),

              const SizedBox(height: 20),

              // Customers Table
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          const Text('Customers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(
                            width: 280,
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Search name or mobile...',
                                prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.muted),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    filteredCustomers.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(40),
                            alignment: Alignment.center,
                            child: const Text('No customers found.', style: TextStyle(color: AppTheme.muted)),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final double minTableWidth = 780;
                                final double effectiveWidth = math.max(constraints.maxWidth, minTableWidth);
                                return SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(minWidth: effectiveWidth),
                                    child: DataTable(
                                      columnSpacing: 18,
                                      horizontalMargin: 16,
                                      dataRowMinHeight: 52,
                                      dataRowMaxHeight: 56,
                                      headingRowColor: WidgetStateProperty.all(const Color(0xFFF7F8FA)),
                                      columns: const [
                                        DataColumn(label: SizedBox(width: 160, child: Text('Customer Name', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 120, child: Text('Mobile', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 100, child: Text('Visits / Orders', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 120, child: Text('Lifetime Spend', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 130, child: Text('Loyalty Status', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 90, child: Text('Action', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                      ],
                                      rows: filteredCustomers.map((cust) {
                                        final isRewardEligible = cust.ordersCount >= service.settings.loyaltyOrderThreshold;
                                        final isRepeat = cust.ordersCount > 1;

                                        return DataRow(
                                          cells: [
                                            DataCell(
                                              SizedBox(
                                                width: 160,
                                                child: InkWell(
                                                  onTap: () => setState(() => _selectedCustomer = cust),
                                                  child: Text(
                                                    cust.name,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orange),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    softWrap: false,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  cust.mobile.isNotEmpty ? cust.mobile : '—',
                                                  maxLines: 1,
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 100,
                                                child: Text(
                                                  '${cust.ordersCount}',
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  currencyFormat.format(cust.totalSpent),
                                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 130,
                                                child: Align(
                                                  alignment: Alignment.centerLeft,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: isRewardEligible
                                                          ? const Color(0xFFFEF3C7)
                                                          : isRepeat
                                                              ? AppTheme.successBg
                                                              : AppTheme.bg,
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                    child: Text(
                                                      isRewardEligible
                                                          ? 'Reward Milestone'
                                                          : isRepeat
                                                              ? 'Repeat Guest'
                                                              : 'Regular',
                                                      style: TextStyle(
                                                        color: isRewardEligible
                                                            ? const Color(0xFFB45309)
                                                            : isRepeat
                                                                ? AppTheme.success
                                                                : AppTheme.muted,
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                      maxLines: 1,
                                                      softWrap: false,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 90,
                                                child: TextButton(
                                                  style: TextButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    minimumSize: Size.zero,
                                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                  ),
                                                  onPressed: () => setState(() => _selectedCustomer = cust),
                                                  child: const Text('View Profile', softWrap: false),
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
                          ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}
