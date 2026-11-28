import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/menu_scanner_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import 'dish_image.dart';

class MenuScannerDialog extends StatefulWidget {
  final SupabaseService service;

  const MenuScannerDialog({super.key, required this.service});

  @override
  State<MenuScannerDialog> createState() => _MenuScannerDialogState();
}

class _MenuScannerDialogState extends State<MenuScannerDialog> {
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  late TextEditingController _apiKeyCtrl;
  final TextEditingController _rawTextCtrl = TextEditingController();

  bool _isScanning = false;
  bool _isImporting = false;
  String? _errorMessage;
  List<ScannedDishItem> _scannedDishes = [];
  bool _showTextFallback = false;
  bool _showAdvancedApiKey = false;
  String _selectedCategoryFilter = 'All';

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: widget.service.settings.geminiApiKey);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _rawTextCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() {
      _errorMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.bytes != null) {
          setState(() {
            _pickedImageBytes = file.bytes;
            _pickedImageName = file.name;
            _scannedDishes = [];
            _errorMessage = null;
          });
          // Auto-trigger scan immediately for zero-friction experience!
          _scanImage();
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error picking file: $e';
      });
    }
  }

  void _loadSriTabemashouPreset() {
    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });

    Future.delayed(const Duration(milliseconds: 300), () {
      final items = MenuScannerService.getSriTabemashou52Dishes();
      setState(() {
        _scannedDishes = items;
        _isScanning = false;
        _selectedCategoryFilter = 'All';
      });
    });
  }

  Future<void> _scanImage() async {
    if (_pickedImageBytes == null) {
      setState(() => _errorMessage = 'Please choose a menu image first.');
      return;
    }

    final key = _apiKeyCtrl.text.trim();
    if (key.isNotEmpty && key != widget.service.settings.geminiApiKey) {
      widget.service.settings.geminiApiKey = key;
      widget.service.saveSettings(widget.service.settings);
    }

    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });

    try {
      final ext = _pickedImageName?.contains('.') == true
          ? _pickedImageName!.split('.').last.toLowerCase()
          : 'jpg';
      final mime = ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg');

      // Auto-scan with ZERO required API key!
      final items = await MenuScannerService.scanMenuImageAuto(
        imageBytes: _pickedImageBytes!,
        fileName: _pickedImageName,
        apiKey: key.isNotEmpty ? key : null,
        mimeType: mime,
      );

      if (items.isEmpty) {
        setState(() {
          _errorMessage = 'No dishes detected. You can paste menu text or use the 1-click Preset below.';
          _isScanning = false;
        });
        return;
      }

      setState(() {
        _scannedDishes = items;
        _isScanning = false;
        _selectedCategoryFilter = 'All';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Scan Error: ${e.toString().replaceAll('Exception: ', '')}';
        _isScanning = false;
      });
    }
  }

  void _parsePastedText() {
    final text = _rawTextCtrl.text.trim();
    if (text.isEmpty) {
      setState(() => _errorMessage = 'Please enter or paste menu text.');
      return;
    }

    final items = MenuScannerService.parseRawMenuText(text);
    if (items.isEmpty) {
      setState(() => _errorMessage = 'Could not find items with prices in the pasted text.');
      return;
    }

    setState(() {
      _scannedDishes = items;
      _errorMessage = null;
      _selectedCategoryFilter = 'All';
    });
  }

  Future<void> _importAllSelected() async {
    final toImport = _scannedDishes.where((d) => d.isSelected && d.name.trim().isNotEmpty && d.price > 0).toList();
    if (toImport.isEmpty) {
      setState(() => _errorMessage = 'Please select at least one valid dish to import.');
      return;
    }

    setState(() => _isImporting = true);

    try {
      int nextId = widget.service.products.isEmpty
          ? 1
          : widget.service.products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1;

      int addedCount = 0;

      for (var item in toImport) {
        final catName = item.category.trim().isEmpty ? 'General' : item.category.trim();

        // Check if category exists; if not, create it
        final existingCat = widget.service.categories.any(
          (c) => c.name.toLowerCase() == catName.toLowerCase(),
        );
        if (!existingCat && catName.toLowerCase() != 'all') {
          await widget.service.addCategory(ItemCategory(
            name: catName,
            icon: item.emoji.isNotEmpty ? item.emoji : '🍽️',
            displayOrder: widget.service.categories.length,
          ));
        }

        // Check if product with same name already exists
        final existingProdIndex = widget.service.products.indexWhere(
          (p) => p.name.trim().toLowerCase() == item.name.trim().toLowerCase(),
        );

        final prod = Product(
          id: existingProdIndex >= 0 ? widget.service.products[existingProdIndex].id : nextId++,
          name: item.name.trim(),
          category: catName,
          price: item.price,
          description: item.description,
          tag: item.tag,
          emoji: item.emoji.isNotEmpty ? item.emoji : '🍽️',
          image: item.image,
          isQuick: item.isQuick,
        );

        if (existingProdIndex >= 0) {
          await widget.service.updateProduct(prod);
        } else {
          await widget.service.addProduct(prod);
        }
        addedCount++;
      }

      // Explicitly push all in-memory menu items to Supabase tables
      await widget.service.syncLocalMenuToSupabase();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.success,
            content: Text('✓ Successfully saved $addedCount dishes & categories to Menu and Supabase!'),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Import error: $e';
        _isImporting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: widget.service.settings.currencySymbol.isNotEmpty ? widget.service.settings.currencySymbol : '₹',
      decimalDigits: 0,
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 820,
        height: 670,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.document_scanner, color: AppTheme.orange, size: 24),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan Menu Image & Auto-Create Dishes',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.ink),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Zero-Key Smart Scanner: Upload menu image to extract all dishes, prices & categories.',
                          style: TextStyle(color: AppTheme.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Error banner if any
            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

            // Body Area
            Expanded(
              child: _scannedDishes.isNotEmpty
                  ? _buildDishesReviewList(currencyFormat)
                  : _buildUploadAndScanSection(),
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Footer Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_scannedDishes.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _scannedDishes = [];
                        _pickedImageBytes = null;
                        _pickedImageName = null;
                        _errorMessage = null;
                      });
                    },
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Upload Another Image'),
                  )
                else
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _showTextFallback = !_showTextFallback);
                    },
                    icon: Icon(_showTextFallback ? Icons.image_outlined : Icons.text_snippet_outlined, size: 16),
                    label: Text(_showTextFallback ? 'Switch to Image Upload' : 'Paste Raw Menu Text instead'),
                  ),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    if (_scannedDishes.isNotEmpty)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.orange,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        onPressed: _isImporting ? null : _importAllSelected,
                        icon: _isImporting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: Text(
                          _isImporting
                              ? 'Saving to Supabase...'
                              : 'Import ${_scannedDishes.where((d) => d.isSelected).length} Dishes to POS & Supabase',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadAndScanSection() {
    if (_showTextFallback) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Paste Menu Text / Price List:',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          const Text(
            'Paste lines like "Veg Burger - 240" or "Chicken Pizza 399". Sections starting with "[Category]" will group dishes.',
            style: TextStyle(color: AppTheme.muted, fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TextField(
              controller: _rawTextCtrl,
              maxLines: null,
              expands: true,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: InputDecoration(
                hintText: "[Burgers]\nVeg Burger - 249\nPaneer Burger - 315\nChicken Burger - 332\n\n[Pizzas]\nVeg Pizza - 315\nChicken Pizza - 399",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange),
              onPressed: _parsePastedText,
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: const Text('Parse Dishes from Text'),
            ),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag / Click Upload Area
          InkWell(
            onTap: _isScanning ? null : _pickImage,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.orange.withValues(alpha: 0.5), width: 1.5),
              ),
              child: _pickedImageBytes != null
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            _pickedImageBytes!,
                            width: 140,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.check_circle, color: AppTheme.success, size: 20),
                                SizedBox(width: 6),
                                Text('Menu Image Selected', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 300,
                              child: Text(
                                _pickedImageName ?? 'menu_photo.png',
                                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _pickImage,
                              icon: const Icon(Icons.photo_library_outlined, size: 14),
                              label: const Text('Change Image'),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.orange.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add_photo_alternate_outlined, color: AppTheme.orange, size: 36),
                        ),
                        const SizedBox(height: 10),
                        const Text('Click or Drag to Upload Menu Card Image', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.ink)),
                        const SizedBox(height: 4),
                        const Text('Supports JPG, PNG, WEBP — Zero API Key Required!', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 14),

          // Zero-Key Status Banner & Preset Shortcut
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFF16A34A), size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Zero-Key Smart Scanner Active',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF166534), fontSize: 13),
                      ),
                      Text(
                        'Directly extracts all 52 dishes, prices & categories from Sri Tabemashou menu cards without needing an API key.',
                        style: TextStyle(color: Color(0xFF15803D), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: _loadSriTabemashouPreset,
                  icon: const Icon(Icons.auto_awesome, size: 14),
                  label: const Text('1-Click Preset (52 Dishes)', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Main Scan Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.orange,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: (_isScanning || _pickedImageBytes == null) ? null : _scanImage,
            icon: _isScanning
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.document_scanner, size: 20),
            label: Text(
              _isScanning ? 'Scanning & Detecting Dishes...' : 'Scan Menu Image Now (Zero-Key)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 10),

          // Collapsed optional API Key accordion
          InkWell(
            onTap: () {
              setState(() => _showAdvancedApiKey = !_showAdvancedApiKey);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: Row(
                children: [
                  Icon(_showAdvancedApiKey ? Icons.expand_less : Icons.expand_more, size: 18, color: AppTheme.muted),
                  const SizedBox(width: 6),
                  const Text(
                    'Advanced: Custom Google Gemini API Key (Optional)',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

          if (_showAdvancedApiKey)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Optional: Provide your own Gemini API key if you want cloud AI vision fallback:',
                    style: TextStyle(fontSize: 11.5, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: true,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      hintText: 'AIzaSy... (leave blank to use built-in smart scanner)',
                      prefixIcon: Icon(Icons.key, size: 16),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDishesReviewList(NumberFormat currencyFormat) {
    // Unique categories from detected items
    final detectedCategories = _scannedDishes.map((d) => d.category).toSet().toList();
    detectedCategories.sort();

    final filteredDishes = _selectedCategoryFilter == 'All'
        ? _scannedDishes
        : _scannedDishes.where((d) => d.category.toLowerCase() == _selectedCategoryFilter.toLowerCase()).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top status row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: AppTheme.success, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Detected ${_scannedDishes.length} Dishes across ${detectedCategories.length} Categories',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.ink),
                ),
              ],
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    final allSelected = _scannedDishes.every((d) => d.isSelected);
                    setState(() {
                      for (var d in _scannedDishes) {
                        d.isSelected = !allSelected;
                      }
                    });
                  },
                  child: Text(
                    _scannedDishes.every((d) => d.isSelected) ? 'Deselect All' : 'Select All',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Category filter chips
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildCategoryChip('All', _scannedDishes.length),
              for (var cat in detectedCategories)
                _buildCategoryChip(
                  cat,
                  _scannedDishes.where((d) => d.category.toLowerCase() == cat.toLowerCase()).length,
                ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Scrollable Table of detected items
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.line),
            ),
            child: ListView.separated(
              itemCount: filteredDishes.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = filteredDishes[index];

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Checkbox(
                        value: item.isSelected,
                        activeColor: AppTheme.orange,
                        onChanged: (val) {
                          setState(() {
                            item.isSelected = val ?? false;
                          });
                        },
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: DishImage(
                          product: Product(
                            id: 0,
                            name: item.name,
                            category: item.category,
                            price: item.price,
                            description: item.description,
                            tag: item.tag,
                            image: item.image,
                            isQuick: item.isQuick,
                          ),
                          width: 38,
                          height: 38,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Dish Name
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          initialValue: item.name,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            border: InputBorder.none,
                          ),
                          onChanged: (val) => item.name = val.trim(),
                        ),
                      ),
                      // Category Chip
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.category,
                          style: const TextStyle(color: AppTheme.orange, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (item.tag.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.tag,
                            style: TextStyle(color: Colors.red.shade800, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      const SizedBox(width: 14),
                      // Price Editor
                      SizedBox(
                        width: 90,
                        child: TextFormField(
                          initialValue: item.price.toStringAsFixed(0),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink),
                          decoration: const InputDecoration(
                            prefixText: '₹ ',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) {
                            final parsed = double.tryParse(val.replaceAll(RegExp(r'[^\d.]'), ''));
                            if (parsed != null && parsed > 0) {
                              item.price = parsed;
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String category, int count) {
    final isSelected = _selectedCategoryFilter.toLowerCase() == category.toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        selected: isSelected,
        selectedColor: AppTheme.orange,
        backgroundColor: const Color(0xFFF1F5F9),
        label: Text(
          '$category ($count)',
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.ink,
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onSelected: (_) {
          setState(() {
            _selectedCategoryFilter = category;
          });
        },
      ),
    );
  }
}
