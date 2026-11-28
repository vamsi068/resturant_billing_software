import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/purchase.dart';
import '../services/supabase_service.dart';
import '../widgets/stat_card.dart';
import '../widgets/stock_image.dart';
import '../theme/app_theme.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  final TextEditingController _searchController = TextEditingController();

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
        final filteredPurchases = service.purchases.where((p) {
          return query.isEmpty || p.item.toLowerCase().contains(query) || p.supplier.toLowerCase().contains(query);
        }).toList();

        final now = DateTime.now();
        final currentMonthStr = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        final monthSpend = service.purchases
            .where((p) => p.purchaseDate.startsWith(currentMonthStr))
            .fold(0.0, (sum, p) => sum + p.total);

        final unpaidSpend = service.purchases
            .where((p) => p.paymentStatus != 'Paid')
            .fold(0.0, (sum, p) => sum + p.total);

        final lowStock = service.inventory.where((i) => i.isLowStock).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Banner
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF17212B), Color(0xFF27394A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PURCHASING INTELLIGENCE',
                              style: TextStyle(color: AppTheme.orange, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Buy smarter. Waste less.',
                              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange),
                          onPressed: () => _showRecordPurchaseDialog(context, service),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Record Purchase'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Track ingredient costs, suppliers, stock alerts and upcoming expiries in one place.',
                      style: TextStyle(color: Color(0xFFD3DBE3), fontSize: 13),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // KPI Stats Grid
              ResponsiveStatGrid(
                cards: [
                  StatCard(title: 'Purchases This Month', value: currencyFormat.format(monthSpend)),
                  StatCard(title: 'Low Stock Alerts', value: '${lowStock.length}', isWarning: lowStock.isNotEmpty),
                  StatCard(title: 'Unpaid Bills', value: currencyFormat.format(unpaidSpend), isWarning: unpaidSpend > 0),
                  StatCard(title: 'Total Purchases', value: '${service.purchases.length}'),
                ],
              ),

              const SizedBox(height: 20),

              // Smart Reorder Suggestions Panel
              if (lowStock.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Smart Reorder Suggestions',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.ink),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${lowStock.length} items need reorder',
                              style: const TextStyle(color: AppTheme.danger, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: lowStock.map((item) {
                          final needed = (item.reorderLevel * 2) - item.qty;
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.bg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    Text('Available: ${item.qty} ${item.unit} · Reorder: ${item.reorderLevel}', style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: () => _showRecordPurchaseDialog(context, service, prefillItem: item.name, prefillQty: needed > 0 ? needed : 5.0, prefillUnit: item.unit),
                                  child: const Text('Create Purchase'),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Purchases Table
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
                          const Text('Purchase Register', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.refresh, size: 20, color: AppTheme.muted),
                                tooltip: 'Refresh from Supabase',
                                onPressed: () => service.syncAllFromSupabase(),
                              ),
                              const SizedBox(width: 4),
                              SizedBox(
                                width: 260,
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    hintText: 'Search item or supplier...',
                                    prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.muted),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    filteredPurchases.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(40),
                            alignment: Alignment.center,
                            child: const Text('No purchases recorded yet.', style: TextStyle(color: AppTheme.muted)),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final double minTableWidth = 970;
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
                                    DataColumn(label: SizedBox(width: 110, child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 160, child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 64, child: Text('Image', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 90, child: Text('Quantity', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 110, child: Text('Unit Price', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 110, child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 140, child: Text('Supplier', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 90, child: Text('Status', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                    DataColumn(label: SizedBox(width: 80, child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                  ],
                                  rows: filteredPurchases.map((purchase) {
                                    String resolvedImage = purchase.image.trim();
                                    if (resolvedImage.isEmpty) {
                                      final invIdx = service.inventory.indexWhere(
                                        (i) => i.name.trim().toLowerCase() == purchase.item.trim().toLowerCase(),
                                      );
                                      if (invIdx >= 0) {
                                        resolvedImage = service.inventory[invIdx].image.trim();
                                      }
                                    }
                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          SizedBox(
                                            width: 110,
                                            child: Text(
                                              purchase.purchaseDate,
                                              softWrap: false,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 160,
                                            child: Text(
                                              purchase.item,
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                              softWrap: false,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 64,
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: StockImage(
                                                imageUrl: resolvedImage,
                                                itemName: purchase.item,
                                                size: 38,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 90,
                                            child: Text(
                                              '${purchase.qty} ${purchase.unit}',
                                              softWrap: false,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 110,
                                            child: Text(
                                              currencyFormat.format(purchase.unitPrice),
                                              softWrap: false,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 110,
                                            child: Text(
                                              currencyFormat.format(purchase.total),
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                              softWrap: false,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 140,
                                            child: Text(
                                              purchase.supplier.isNotEmpty ? purchase.supplier : '—',
                                              softWrap: false,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 90,
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: purchase.paymentStatus == 'Paid' ? AppTheme.successBg : AppTheme.dangerBg,
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  purchase.paymentStatus,
                                                  style: TextStyle(
                                                    color: purchase.paymentStatus == 'Paid' ? AppTheme.success : AppTheme.danger,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 80,
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: IconButton(
                                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                                tooltip: 'Delete Purchase',
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                                onPressed: () => service.deletePurchase(purchase.id),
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

  void _showRecordPurchaseDialog(
    BuildContext context,
    SupabaseService service, {
    String prefillItem = '',
    double prefillQty = 1.0,
    String prefillUnit = 'kg',
  }) {
    final itemCtrl = TextEditingController(text: prefillItem);
    final qtyCtrl = TextEditingController(text: prefillQty.toStringAsFixed(1));
    final unitCtrl = TextEditingController(text: prefillUnit);
    final priceCtrl = TextEditingController();
    final supplierCtrl = TextEditingController();
    final imageUrlCtrl = TextEditingController();
    PickedStockImage? pickedImage;
    bool isSaving = false;
    String paymentStatus = 'Paid';
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (prefillItem.trim().isNotEmpty) {
      final invIdx = service.inventory.indexWhere(
        (i) => i.name.trim().toLowerCase() == prefillItem.trim().toLowerCase(),
      );
      if (invIdx >= 0 && service.inventory[invIdx].image.isNotEmpty) {
        imageUrlCtrl.text = service.inventory[invIdx].image;
      }
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Record Ingredient Purchase', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: itemCtrl,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(labelText: 'Item Name'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity'))),
                          const SizedBox(width: 8),
                          Expanded(child: TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit (kg/L/pcs)'))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Price (₹)'))),
                          const SizedBox(width: 8),
                          Expanded(child: TextField(controller: supplierCtrl, decoration: const InputDecoration(labelText: 'Supplier Name'))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: paymentStatus,
                        decoration: const InputDecoration(labelText: 'Payment Status'),
                        items: ['Paid', 'Pending (Credit)'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => paymentStatus = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          StockImage(
                            imageUrl: imageUrlCtrl.text.trim(),
                            itemName: itemCtrl.text.trim().isNotEmpty ? itemCtrl.text.trim() : 'P',
                            size: 46,
                            previewBytes: pickedImage?.bytes,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: imageUrlCtrl,
                              onChanged: (_) => setDialogState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Image URL (optional)',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.ink,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              try {
                                final picked = await pickStockImageFile();
                                if (picked != null) {
                                  setDialogState(() {
                                    pickedImage = picked;
                                    imageUrlCtrl.clear();
                                  });
                                }
                              } catch (e) {
                                debugPrint('Purchase image picker error: $e');
                              }
                            },
                            icon: const Icon(Icons.folder_open, size: 16),
                            label: const Text('Pick Image'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final item = itemCtrl.text.trim();
                          final qty = double.tryParse(qtyCtrl.text) ?? 1.0;
                          final unit = unitCtrl.text.trim();
                          final total = double.tryParse(priceCtrl.text) ?? 0.0;
                          final supplier = supplierCtrl.text.trim();

                          if (item.isNotEmpty && total > 0) {
                            setDialogState(() => isSaving = true);
                            final imageUrl = await resolveAndUploadStockImage(
                              service,
                              picked: pickedImage,
                              urlInput: imageUrlCtrl.text,
                              fallbackName: '${item.toLowerCase().replaceAll(' ', '_')}.jpg',
                            );
                            final purchase = PurchaseItem(
                              id: 'PUR-${const Uuid().v4().substring(0, 8)}',
                              item: item,
                              qty: qty,
                              unit: unit.isNotEmpty ? unit : 'kg',
                              unitPrice: qty > 0 ? total / qty : total,
                              total: total,
                              supplier: supplier,
                              purchaseDate: dateStr,
                              paymentStatus: paymentStatus,
                              image: imageUrl,
                            );
                            final err = await service.recordPurchase(purchase);
                            if (ctx.mounted) {
                              setDialogState(() => isSaving = false);
                              if (err != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text('Failed to save purchase to Supabase: $err'),
                                  ),
                                );
                              } else {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.success,
                                    content: Text('Purchase saved to purchases & inventory tables!'),
                                  ),
                                );
                              }
                            }
                          }
                        },
                  child: Text(isSaving ? 'Saving...' : 'Save Purchase'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
