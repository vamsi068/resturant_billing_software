import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import '../services/supabase_service.dart';
import '../services/csv_export_service.dart';
import '../widgets/stat_card.dart';
import '../theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final TextEditingController _searchController = TextEditingController();
  DateTime? _fromDate;
  DateTime? _toDate;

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
        final query = _searchController.text.trim().toLowerCase();

        final filteredOrders = service.orders.where((o) {
          final matchesSearch = query.isEmpty || o.id.toLowerCase().contains(query) || o.customerName.toLowerCase().contains(query);
          bool matchesDate = true;
          if (_fromDate != null && o.date.isNotEmpty) {
            final od = DateTime.tryParse(o.date);
            if (od != null && od.isBefore(_fromDate!)) matchesDate = false;
          }
          if (_toDate != null && o.date.isNotEmpty) {
            final od = DateTime.tryParse(o.date);
            if (od != null && od.isAfter(_toDate!.add(const Duration(days: 1)))) matchesDate = false;
          }
          return matchesSearch && matchesDate;
        }).toList();

        final filteredPurchases = service.purchases.where((p) {
          final matchesSearch = query.isEmpty || p.item.toLowerCase().contains(query) || p.supplier.toLowerCase().contains(query);
          bool matchesDate = true;
          if (_fromDate != null && p.purchaseDate.isNotEmpty) {
            final pd = DateTime.tryParse(p.purchaseDate);
            if (pd != null && pd.isBefore(_fromDate!)) matchesDate = false;
          }
          if (_toDate != null && p.purchaseDate.isNotEmpty) {
            final pd = DateTime.tryParse(p.purchaseDate);
            if (pd != null && pd.isAfter(_toDate!.add(const Duration(days: 1)))) matchesDate = false;
          }
          return matchesSearch && matchesDate;
        }).toList();

        final filteredExpenses = service.expenses.where((e) {
          final matchesSearch = query.isEmpty || e.title.toLowerCase().contains(query) || e.category.toLowerCase().contains(query);
          bool matchesDate = true;
          if (_fromDate != null && e.expenseDate.isNotEmpty) {
            final ed = DateTime.tryParse(e.expenseDate);
            if (ed != null && ed.isBefore(_fromDate!)) matchesDate = false;
          }
          if (_toDate != null && e.expenseDate.isNotEmpty) {
            final ed = DateTime.tryParse(e.expenseDate);
            if (ed != null && ed.isAfter(_toDate!.add(const Duration(days: 1)))) matchesDate = false;
          }
          return matchesSearch && matchesDate;
        }).toList();

        final totalSales = filteredOrders.fold(0.0, (sum, o) => sum + o.total);
        final totalPurchases = filteredPurchases.fold(0.0, (sum, p) => sum + p.total);
        final totalExpenses = filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);
        final netCashFlow = totalSales - totalPurchases - totalExpenses;

        // Top selling items
        final itemCounts = <String, int>{};
        for (var o in filteredOrders) {
          for (var item in o.items) {
            itemCounts[item.product.name] = (itemCounts[item.product.name] ?? 0) + item.qty;
          }
        }
        final topSelling = itemCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final top8 = topSelling.take(8).toList();

        return LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 900;

            final topSellingCard = Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Top Selling Items', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 14),
                  if (top8.isEmpty)
                    const Text('No sales recorded in this date range.', style: TextStyle(color: AppTheme.muted, fontSize: 13))
                  else
                    ...top8.map((e) {
                      final maxVal = top8.first.value > 0 ? top8.first.value : 1;
                      final ratio = e.value / maxVal;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                                Text('${e.value} sold', style: const TextStyle(color: AppTheme.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 8,
                                backgroundColor: AppTheme.bg,
                                valueColor: const AlwaysStoppedAnimation(AppTheme.orange),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );

            final expensesCard = Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Expenses & Salaries', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(currencyFormat.format(totalExpenses), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.danger)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filteredExpenses.isEmpty)
                    const Text('No operating expenses recorded yet.', style: TextStyle(color: AppTheme.muted, fontSize: 13))
                  else
                    ...filteredExpenses.take(8).map((exp) {
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppTheme.line)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exp.title,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${exp.category} · ${exp.expenseDate}',
                                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              children: [
                                Text(currencyFormat.format(exp.amount), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.danger, fontSize: 13)),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                  onPressed: () => service.deleteExpense(exp.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );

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
                          const Text('Financial Reports', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                          ElevatedButton.icon(
                            onPressed: () => CsvExportService.exportFinancialReport(
                              orders: filteredOrders,
                              purchases: filteredPurchases,
                              expenses: filteredExpenses,
                              context: context,
                            ),
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: const Text('Export CSV'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text('Live overview of revenue, purchasing costs, expenses and net cash flow.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // KPI Stats
                  ResponsiveStatGrid(
                    cards: [
                      StatCard(title: 'Gross Revenue (Sales)', value: currencyFormat.format(totalSales)),
                      StatCard(title: 'Ingredient Purchases', value: currencyFormat.format(totalPurchases)),
                      StatCard(title: 'Operating Expenses', value: currencyFormat.format(totalExpenses)),
                      StatCard(
                        title: 'Net Cash Flow',
                        value: currencyFormat.format(netCashFlow),
                        isWarning: netCashFlow < 0,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Filter Toolbar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _fromDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) setState(() => _fromDate = picked);
                              },
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: Text(_fromDate == null ? 'From Date' : DateFormat('dd/MM/yy').format(_fromDate!)),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _toDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) setState(() => _toDate = picked);
                              },
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: Text(_toDate == null ? 'To Date' : DateFormat('dd/MM/yy').format(_toDate!)),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _fromDate = null;
                                  _toDate = null;
                                });
                              },
                              child: const Text('All Time'),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.ink),
                          onPressed: () => _showRecordExpenseDialog(context, service),
                          icon: const Icon(Icons.receipt, size: 18),
                          label: const Text('Record Expense / Salary'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Visual Breakdown Cards
                  if (!isNarrow)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: topSellingCard),
                        const SizedBox(width: 16),
                        Expanded(child: expensesCard),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        topSellingCard,
                        const SizedBox(height: 16),
                        expensesCard,
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showRecordExpenseDialog(BuildContext context, SupabaseService service) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String category = 'Salary';
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Record Operating Expense', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Description (e.g. Staff salary, Rent, Repair)')),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Expense Category'),
                      items: ['Salary', 'Rent', 'Maintenance', 'Utilities', 'Transport', 'Other']
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => category = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹)')),
                    const SizedBox(height: 10),
                    TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)')),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    final amount = double.tryParse(amountCtrl.text) ?? 0.0;
                    if (title.isNotEmpty && amount > 0) {
                      final exp = ExpenseItem(
                        id: 'EXP-${const Uuid().v4().substring(0, 8)}',
                        title: title,
                        category: category,
                        amount: amount,
                        expenseDate: dateStr,
                        notes: notesCtrl.text.trim(),
                      );
                      service.recordExpense(exp);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense saved!')));
                    }
                  },
                  child: const Text('Save Expense'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
