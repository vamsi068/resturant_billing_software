import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/inventory_item.dart';
import '../models/inventory_usage_log.dart';
import '../services/supabase_service.dart';
import '../services/csv_export_service.dart';
import '../widgets/stat_card.dart';
import '../widgets/stock_image.dart';
import '../widgets/stock_usage_dialog.dart';
import '../theme/app_theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _unitController = TextEditingController(text: 'kg');
  final TextEditingController _imageUrlController = TextEditingController();
  PickedStockImage? _pickedImage;
  bool _isSaving = false;
  int _editingIndex = -1;

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _qtyController.dispose();
    _unitController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _clearForm() {
    setState(() {
      _editingIndex = -1;
      _nameController.clear();
      _qtyController.clear();
      _unitController.text = 'kg';
      _imageUrlController.clear();
      _pickedImage = null;
    });
  }

  InventoryItem? _findTargetInventoryItem(SupabaseService service) {
    if (_editingIndex >= 0 && _editingIndex < service.inventory.length) {
      return service.inventory[_editingIndex];
    }
    final typedName = _nameController.text.trim().toLowerCase();
    if (typedName.isEmpty) return null;
    for (final item in service.inventory) {
      if (item.name.trim().toLowerCase() == typedName) {
        return item;
      }
    }
    return null;
  }

  Future<void> _saveStock(SupabaseService service) async {
    final name = _nameController.text.trim();
    final enteredQty = double.tryParse(_qtyController.text.trim()) ?? 0.0;
    final unit = _unitController.text.trim();

    if (name.isEmpty || unit.isEmpty) return;

    final existingItem = _findTargetInventoryItem(service);
    double finalQty = enteredQty;

    if (existingItem != null) {
      if (enteredQty < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.red,
            content: Text('Used quantity cannot be negative.'),
          ),
        );
        return;
      }
      if (enteredQty > existingItem.qty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text('Used qty ($enteredQty) exceeds available qty (${existingItem.qty} ${existingItem.unit}).'),
          ),
        );
        return;
      }
      finalQty = double.parse((existingItem.qty - enteredQty).toStringAsFixed(3));
    }

    if (_isSaving) return;
    setState(() => _isSaving = true);

    final uploadedImageUrl = await resolveAndUploadStockImage(
      service,
      picked: _pickedImage,
      urlInput: _imageUrlController.text,
      fallbackName: '${name.toLowerCase().replaceAll(' ', '_')}.jpg',
    );
    final finalImageUrl = uploadedImageUrl.isNotEmpty
        ? uploadedImageUrl
        : (existingItem?.image ?? '');

    final item = InventoryItem(
      id: existingItem?.id,
      name: name,
      qty: finalQty,
      unit: unit,
      reorderLevel: existingItem?.reorderLevel ?? 3.0,
      image: finalImageUrl,
    );
    final err = await service.addOrUpdateInventory(item);
    if (err == null && existingItem != null && enteredQty > 0) {
      await service.recordInventoryUsage(
        InventoryUsageLog(
          id: 'USG-${const Uuid().v4().substring(0, 8)}',
          itemName: item.name,
          usedQty: enteredQty,
          previousQty: existingItem.qty,
          balanceQty: finalQty,
          unit: unit,
          usedAt: DateTime.now(),
        ),
      );
    }
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text('Failed to update inventory table: $err'),
        ),
      );
    } else {
      _clearForm();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.success,
          content: Text(
            existingItem != null
                ? 'Updated ${item.name}: Balance Qty $finalQty ${item.unit} saved to inventory table!'
                : 'Stock saved to Supabase inventory table!',
          ),
        ),
      );
    }
  }

  Widget _buildImagePickerRow(SupabaseService service, InventoryItem? targetExisting) {
    final previewUrl = _imageUrlController.text.trim().isNotEmpty
        ? _imageUrlController.text.trim()
        : (targetExisting != null ? resolveStockImageUrl(service, targetExisting) : '');
    final previewName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (targetExisting?.name ?? 'I');

    return Row(
      children: [
        StockImage(
          imageUrl: previewUrl,
          itemName: previewName,
          size: 42,
          previewBytes: _pickedImage?.bytes,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _imageUrlController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Item Image URL (optional)',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.ink,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            textStyle: const TextStyle(fontSize: 12),
          ),
          onPressed: () async {
            try {
              final picked = await pickStockImageFile();
              if (picked != null && mounted) {
                setState(() {
                  _pickedImage = picked;
                  _imageUrlController.clear();
                });
              }
            } catch (e) {
              debugPrint('Inventory image picker error: $e');
            }
          },
          icon: const Icon(Icons.folder_open, size: 16),
          label: const Text('Pick Image'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final query = _searchController.text.trim().toLowerCase();
        final filteredItems = service.inventory.where((i) {
          return query.isEmpty || i.name.toLowerCase().contains(query);
        }).toList();

        final lowStockCount = service.inventory.where((i) => i.isLowStock).length;
        final totalUnits = service.inventory.fold(0.0, (sum, i) => sum + i.qty);
        final targetExisting = _findTargetInventoryItem(service);
        final enteredUsedQty = double.tryParse(_qtyController.text.trim()) ?? 0.0;
        final previewBalanceQty = targetExisting != null
            ? double.parse((targetExisting.qty - enteredUsedQty).toStringAsFixed(3))
            : null;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 800;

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
                          const Text('Stock Inventory', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                          ElevatedButton.icon(
                            onPressed: () => CsvExportService.exportInventory(filteredItems, context),
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: const Text('Export CSV'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text('Track stock levels, update quantities and catch low-stock items.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // KPI Stats
                  ResponsiveStatGrid(
                    cards: [
                      StatCard(title: 'Stock Products', value: '${service.inventory.length}'),
                      StatCard(title: 'Low Stock Alerts', value: '$lowStockCount', isWarning: lowStockCount > 0),
                      StatCard(title: 'Total Stock Units', value: totalUnits.toStringAsFixed(1)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Add / Update Stock Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _editingIndex >= 0 ? 'Update Stock Usage (Original Qty - Used Qty = Balance Qty)' : 'Add / Update Stock Item',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.ink),
                        ),
                        if (targetExisting != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7ED),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFED7AA)),
                            ),
                            child: Text(
                              'Original Qty: ${targetExisting.qty} ${targetExisting.unit}  −  Used Qty: $enteredUsedQty ${targetExisting.unit}  =  Balance Qty: ${previewBalanceQty ?? targetExisting.qty} ${targetExisting.unit}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: (previewBalanceQty ?? 0) < 0 ? Colors.red : AppTheme.ink,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (!isNarrow)
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: _nameController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(labelText: 'Product Name'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _qtyController,
                                  onChanged: (_) => setState(() {}),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    labelText: targetExisting != null ? 'Used Qty' : 'Quantity',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _unitController,
                                  decoration: const InputDecoration(labelText: 'Unit (kg, L, pcs)'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton(
                                onPressed: () => _saveStock(service),
                                child: Text(_editingIndex >= 0 ? 'Update Stock' : 'Save Stock'),
                              ),
                              if (_editingIndex >= 0) ...[
                                const SizedBox(width: 8),
                                TextButton(onPressed: _clearForm, child: const Text('Cancel')),
                              ],
                            ],
                          )
                        else
                          Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: _nameController,
                                      onChanged: (_) => setState(() {}),
                                      decoration: const InputDecoration(labelText: 'Product Name'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: _qtyController,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: InputDecoration(
                                        labelText: targetExisting != null ? 'Used Qty' : 'Quantity',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _unitController,
                                      decoration: const InputDecoration(labelText: 'Unit (kg, L, pcs)'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton(
                                    onPressed: () => _saveStock(service),
                                    child: Text(_editingIndex >= 0 ? 'Update' : 'Save'),
                                  ),
                                  if (_editingIndex >= 0) ...[
                                    const SizedBox(width: 6),
                                    TextButton(onPressed: _clearForm, child: const Text('Cancel')),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        const SizedBox(height: 12),
                        _buildImagePickerRow(service, targetExisting),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Inventory Register Table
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
                              const Text('Stock Register', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
                                        hintText: 'Search stock...',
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
                        filteredItems.isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(40),
                                alignment: Alignment.center,
                                child: const Text('No inventory records found.', style: TextStyle(color: AppTheme.muted)),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    return SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minWidth: constraints.maxWidth > 840 ? constraints.maxWidth : 840,
                                        ),
                                        child: DataTable(
                                          columnSpacing: 20,
                                          horizontalMargin: 16,
                                          dataRowMinHeight: 52,
                                          dataRowMaxHeight: 56,
                                          headingRowColor: WidgetStateProperty.all(const Color(0xFFF7F8FA)),
                                          columns: const [
                                            DataColumn(label: SizedBox(width: 180, child: Text('Product', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                            DataColumn(label: SizedBox(width: 64, child: Text('Image', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                            DataColumn(label: SizedBox(width: 90, child: Text('Quantity', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                            DataColumn(label: SizedBox(width: 80, child: Text('Unit', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                            DataColumn(label: SizedBox(width: 100, child: Text('Status', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                            DataColumn(label: SizedBox(width: 132, child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                          ],
                                          rows: filteredItems.map((item) {
                                            final realIndex = service.inventory.indexOf(item);
                                            final resolvedImage = resolveStockImageUrl(service, item);
                                            void openItemDetails() => showInventoryUsageDialog(context, service, item);

                                            return DataRow(
                                              cells: [
                                                DataCell(
                                                  SizedBox(
                                                    width: 180,
                                                    child: Text(
                                                      item.name,
                                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  onTap: openItemDetails,
                                                ),
                                                DataCell(
                                                  SizedBox(
                                                    width: 64,
                                                    child: Align(
                                                      alignment: Alignment.centerLeft,
                                                      child: StockImage(
                                                        imageUrl: resolvedImage,
                                                        itemName: item.name,
                                                        size: 38,
                                                      ),
                                                    ),
                                                  ),
                                                  onTap: openItemDetails,
                                                ),
                                                DataCell(
                                                  SizedBox(
                                                    width: 90,
                                                    child: Text('${item.qty}', softWrap: false),
                                                  ),
                                                  onTap: openItemDetails,
                                                ),
                                                DataCell(
                                                  SizedBox(
                                                    width: 80,
                                                    child: Text(item.unit, softWrap: false),
                                                  ),
                                                  onTap: openItemDetails,
                                                ),
                                                DataCell(
                                                  SizedBox(
                                                    width: 100,
                                                    child: Align(
                                                      alignment: Alignment.centerLeft,
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: item.isLowStock ? AppTheme.dangerBg : AppTheme.successBg,
                                                          borderRadius: BorderRadius.circular(12),
                                                        ),
                                                        child: Text(
                                                          item.isLowStock ? 'Low Stock' : 'In Stock',
                                                          style: TextStyle(
                                                            color: item.isLowStock ? AppTheme.danger : AppTheme.success,
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                          softWrap: false,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  onTap: openItemDetails,
                                                ),
                                                DataCell(
                                                  SizedBox(
                                                    width: 132,
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        IconButton(
                                                          icon: const Icon(Icons.bar_chart_rounded, size: 18, color: Color(0xFF2563EB)),
                                                          tooltip: 'View Usage & Balance Graph',
                                                          visualDensity: VisualDensity.compact,
                                                          padding: EdgeInsets.zero,
                                                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                                          onPressed: openItemDetails,
                                                        ),
                                                        IconButton(
                                                          icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.ink),
                                                          tooltip: 'Edit Stock',
                                                          visualDensity: VisualDensity.compact,
                                                          padding: EdgeInsets.zero,
                                                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                                          onPressed: () {
                                                            setState(() {
                                                              _editingIndex = realIndex;
                                                              _nameController.text = item.name;
                                                              _qtyController.clear();
                                                              _unitController.text = item.unit;
                                                              _imageUrlController.text = resolvedImage;
                                                              _pickedImage = null;
                                                            });
                                                          },
                                                        ),
                                                        IconButton(
                                                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                                          tooltip: 'Delete Stock',
                                                          visualDensity: VisualDensity.compact,
                                                          padding: EdgeInsets.zero,
                                                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                                          onPressed: () => service.deleteInventory(realIndex),
                                                        ),
                                                      ],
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
      },
    );
  }
}
