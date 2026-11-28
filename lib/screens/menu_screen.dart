import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/supabase_service.dart';
import '../services/file_helper.dart';
import '../widgets/dish_image.dart';
import '../widgets/stat_card.dart';
import '../widgets/menu_scanner_dialog.dart';
import '../theme/app_theme.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';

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
        final activeCats = service.activeCategories;
        final effectiveCategory = activeCats.any(
          (c) => c.name.trim().toLowerCase() == _selectedCategory.trim().toLowerCase(),
        )
            ? _selectedCategory
            : 'All';

        final query = _searchController.text.trim().toLowerCase();

        final filtered = service.products.where((p) {
          final matchesCat = effectiveCategory == 'All' ||
              p.category.trim().toLowerCase() == effectiveCategory.trim().toLowerCase();
          final matchesQuery = query.isEmpty || p.name.toLowerCase().contains(query);
          return matchesCat && matchesQuery;
        }).toList();

        final quickItemsCount = service.products.where((p) => p.isQuick).length;

        return LayoutBuilder(
          builder: (context, constraints) {
            // Dynamic Grid Sizing from Settings (Default 5-6 columns or user choice)
            int crossAxisCount;
            if (constraints.maxWidth < 500) {
              crossAxisCount = 2;
            } else if (constraints.maxWidth < 750) {
              crossAxisCount = 3;
            } else if (constraints.maxWidth < 1100) {
              crossAxisCount = service.settings.menuGridColumns > 0
                  ? service.settings.menuGridColumns.clamp(3, 4)
                  : 4;
            } else {
              crossAxisCount = service.settings.menuGridColumns > 0
                  ? service.settings.menuGridColumns.clamp(4, 7)
                  : 5;
            }

            double menuChildAspectRatio = 0.82;
            if (crossAxisCount == 2) {
              menuChildAspectRatio = 0.88;
            } else if (crossAxisCount == 3) {
              menuChildAspectRatio = 0.84;
            } else if (crossAxisCount == 4) {
              menuChildAspectRatio = 0.80;
            } else if (crossAxisCount == 5) {
              menuChildAspectRatio = 0.77;
            } else {
              menuChildAspectRatio = 0.74;
            }

            return SingleChildScrollView(
              padding: EdgeInsets.all(constraints.maxWidth < 600 ? 14 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Responsive Header: Title, Description, and Action Buttons (Zero Overflow)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Menu Management',
                        style: TextStyle(
                          fontSize: constraints.maxWidth < 600 ? 20 : 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Manage dish details, prices, categories, local images and quick shortcuts.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF2563EB),
                              side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            onPressed: () async {
                              await service.syncAllFromSupabase();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppTheme.success,
                                    content: Text('✓ Fetched ${service.products.length} menu items from Supabase!'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.cloud_download_outlined, size: 18),
                            label: const Text('Fetch from Supabase', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF16A34A),
                              side: const BorderSide(color: Color(0xFF16A34A), width: 1.5),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            onPressed: () async {
                              final res = await service.syncLocalMenuToSupabase();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppTheme.success,
                                    content: Text('✓ Synced ${res['products']} dishes and ${res['categories']} categories to Supabase!'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                            label: const Text('Sync to Supabase', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.orange,
                              side: const BorderSide(color: AppTheme.orange, width: 1.5),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            onPressed: () {
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => MenuScannerDialog(service: service),
                              );
                            },
                            icon: const Icon(Icons.document_scanner_outlined, size: 18),
                            label: const Text('Scan Menu Image (AI)', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.orange,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            onPressed: () => _showProductDialog(context, service, null),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Menu Item', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Summary Stats
                  ResponsiveStatGrid(
                    cards: [
                      StatCard(title: 'All Dishes', value: '${service.products.length}'),
                      StatCard(title: 'Categories', value: '${activeCats.where((c) => c.name != 'All').length}'),
                      StatCard(title: 'Quick Item Shortcuts', value: '$quickItemsCount'),
                      StatCard(title: 'Bestsellers', value: '${service.products.where((p) => p.tag.isNotEmpty).length}'),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Search & Category Filter
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Search dish by name...',
                            prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.muted),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Category Chips (only categories present in menu + All)
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: activeCats.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (context, i) {
                              final cat = activeCats[i];
                              final isSelected = effectiveCategory.trim().toLowerCase() == cat.name.trim().toLowerCase();
                              final catCount = cat.name == 'All'
                                  ? service.products.length
                                  : service.products
                                      .where((p) => p.category.trim().toLowerCase() == cat.name.trim().toLowerCase())
                                      .length;

                              return ChoiceChip(
                                avatar: cat.name == 'All'
                                    ? const Icon(Icons.grid_view_rounded, size: 14)
                                    : (cat.realImageUrl.isNotEmpty
                                        ? ClipOval(
                                            child: Image.network(
                                              cat.realImageUrl,
                                              width: 18,
                                              height: 18,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => Text(cat.icon, style: const TextStyle(fontSize: 10)),
                                            ),
                                          )
                                        : (cat.icon.isNotEmpty ? Text(cat.icon, style: const TextStyle(fontSize: 12)) : null)),
                                label: Text('${cat.name} ($catCount)'),
                                selected: isSelected,
                                selectedColor: AppTheme.orange,
                                labelStyle: TextStyle(
                                  color: isSelected ? Colors.white : AppTheme.ink,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 12,
                                ),
                                onSelected: (val) {
                                  if (val) setState(() => _selectedCategory = cat.name);
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Products Grid (Dynamic 5-6 Columns)
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Text('No dishes found.', style: TextStyle(color: AppTheme.muted)),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: menuChildAspectRatio,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final p = filtered[index];
                        return Container(
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.line),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 1)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Food Photo / Dish Image
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    DishImage(
                                      product: p,
                                      borderRadius: 10,
                                      fit: BoxFit.cover,
                                    ),
                                    if (p.tag.isNotEmpty)
                                      Positioned(
                                        top: 5,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                          decoration: const BoxDecoration(
                                            color: Colors.red,
                                            borderRadius: BorderRadius.horizontal(left: Radius.circular(4)),
                                          ),
                                          child: Text(
                                            p.tag,
                                            style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    if (p.isQuick)
                                      Positioned(
                                        top: 5,
                                        left: 5,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.successBg,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            'QUICK',
                                            style: TextStyle(color: AppTheme.success, fontSize: 7.5, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      p.category,
                                      style: const TextStyle(color: AppTheme.orange, fontSize: 9, fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      p.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.ink),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (p.variants.isNotEmpty)
                                      Text(
                                        p.variants.map((v) => v.name).join(' · '),
                                        style: const TextStyle(color: AppTheme.muted, fontSize: 8.5, fontWeight: FontWeight.w500),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            currencyFormat.format(p.price),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppTheme.ink),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            InkWell(
                                              onTap: () => _showProductDialog(context, service, p),
                                              child: const Padding(
                                                padding: EdgeInsets.all(2),
                                                child: Icon(Icons.edit_outlined, size: 14, color: AppTheme.ink),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            InkWell(
                                              onTap: () async {
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: Text('Delete ${p.name}?'),
                                                    content: const Text('Are you sure you want to remove this dish from the menu?'),
                                                    actions: [
                                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                                      ElevatedButton(
                                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                                        onPressed: () => Navigator.pop(ctx, true),
                                                        child: const Text('Delete'),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirm == true) {
                                                  await service.deleteProduct(p.id);
                                                }
                                              },
                                              child: const Padding(
                                                padding: EdgeInsets.all(2),
                                                child: Icon(Icons.delete_outline, size: 15, color: Colors.red),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _resolveCategoryPresetImageUrl(ItemCategory cat, List<Product> products) {
    final direct = cat.image?.trim() ?? '';
    if (direct.isNotEmpty) {
      return direct;
    }

    final catLower = cat.name.trim().toLowerCase();
    for (final p in products) {
      if (p.category.trim().toLowerCase() == catLower && p.image.trim().isNotEmpty) {
        return p.image.trim();
      }
    }

    return '';
  }

  List<Map<String, String>> _buildCategoryQuickPresets(
    SupabaseService service,
    List<ItemCategory> extraCategories,
    String currentCategory,
  ) {
    final presetCats = <ItemCategory>[];
    final seenLower = <String>{'all'};

    for (final cat in service.activeCategories) {
      final key = cat.name.trim().toLowerCase();
      if (key.isEmpty || seenLower.contains(key)) continue;
      presetCats.add(cat);
      seenLower.add(key);
    }

    for (final cat in extraCategories) {
      final key = cat.name.trim().toLowerCase();
      if (key.isEmpty || seenLower.contains(key)) continue;
      presetCats.add(cat);
      seenLower.add(key);
    }

    final currentKey = currentCategory.trim().toLowerCase();
    if (currentKey.isNotEmpty && !seenLower.contains(currentKey)) {
      final existingMeta = service.categories.firstWhere(
        (c) => c.name.trim().toLowerCase() == currentKey,
        orElse: () => ItemCategory(name: currentCategory.trim(), icon: '🍽️'),
      );
      presetCats.add(existingMeta);
      seenLower.add(currentKey);
    }

    return presetCats.map((cat) {
      final icon = cat.icon.trim().isNotEmpty ? cat.icon.trim() : '🍽️';
      return {
        'label': '$icon ${cat.name.trim()}',
        'name': cat.name.trim(),
        'url': _resolveCategoryPresetImageUrl(cat, service.products),
      };
    }).toList();
  }

  void _showProductDialog(BuildContext context, SupabaseService service, Product? product) {
    final isEdit = product != null;
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final priceCtrl = TextEditingController(text: product != null ? product.price.toStringAsFixed(0) : '');
    final emojiCtrl = TextEditingController(text: product?.emoji ?? '🍽️');
    final urlCtrl = TextEditingController(text: product?.image ?? '');
    final variantRows = <({TextEditingController name, TextEditingController price})>[
      if (product != null)
        for (final v in product.variants)
          (
            name: TextEditingController(text: v.name),
            price: TextEditingController(text: v.price.toStringAsFixed(0)),
          ),
    ];
    const quickVariantLabels = ['Mini', 'Small', 'Medium', 'Large', 'Half', 'Full'];

    final availableDropdownCategories = <ItemCategory>[];
    final dropdownSeen = <String>{'all'};
    for (final c in service.activeCategories) {
      final k = c.name.trim().toLowerCase();
      if (k.isNotEmpty && !dropdownSeen.contains(k)) {
        availableDropdownCategories.add(c);
        dropdownSeen.add(k);
      }
    }
    for (final c in service.categories) {
      final k = c.name.trim().toLowerCase();
      if (k.isNotEmpty && !dropdownSeen.contains(k)) {
        availableDropdownCategories.add(c);
        dropdownSeen.add(k);
      }
    }
    if (product != null && product.category.trim().isNotEmpty) {
      final pk = product.category.trim().toLowerCase();
      if (!dropdownSeen.contains(pk)) {
        availableDropdownCategories.add(ItemCategory(name: product.category.trim(), icon: product.emoji));
        dropdownSeen.add(pk);
      }
    }

    String category = (product != null && product.category.trim().isNotEmpty)
        ? availableDropdownCategories
            .firstWhere(
              (c) => c.name.trim().toLowerCase() == product.category.trim().toLowerCase(),
              orElse: () => ItemCategory(name: product.category.trim()),
            )
            .name
        : (availableDropdownCategories.isNotEmpty ? availableDropdownCategories.first.name : 'General');

    final List<ItemCategory> dialogAddedCategories = [];
    bool isQuick = product?.isQuick ?? false;
    bool isBestseller = product?.tag == 'Bestseller';
    Uint8List? pickedImageBytes;
    String? pickedImageName;
    String? pickedImagePath;
    bool isUploading = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final hasImage = pickedImageBytes != null || urlCtrl.text.trim().isNotEmpty;
            final categoryPresets = _buildCategoryQuickPresets(service, dialogAddedCategories, category);

            return AlertDialog(
              title: Text(isEdit ? 'Edit Menu Dish' : 'Add New Dish', style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Preview Box
                      Container(
                        height: 160,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.line),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (pickedImageBytes != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: Image.memory(
                                  pickedImageBytes!,
                                  width: double.infinity,
                                  height: 160,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else if (pickedImagePath != null && pickedImagePath!.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: buildPlatformFileImage(
                                  pickedImagePath!,
                                  width: double.infinity,
                                  height: 160,
                                  fit: BoxFit.cover,
                                  fallback: Text(emojiCtrl.text.isNotEmpty ? emojiCtrl.text : '🍽️', style: const TextStyle(fontSize: 56)),
                                ),
                              )
                            else if (urlCtrl.text.trim().isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: DishImage(
                                  product: Product(
                                    id: 0,
                                    name: nameCtrl.text,
                                    category: category,
                                    price: 0,
                                    image: urlCtrl.text.trim(),
                                    emoji: emojiCtrl.text,
                                  ),
                                  width: double.infinity,
                                  height: 160,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Text(emojiCtrl.text.isNotEmpty ? emojiCtrl.text : '🍽️', style: const TextStyle(fontSize: 56)),

                            // Remove Image Button Overlay
                            if (hasImage)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: InkWell(
                                  onTap: () {
                                    setDialogState(() {
                                      pickedImageBytes = null;
                                      pickedImageName = null;
                                      pickedImagePath = null;
                                      urlCtrl.clear();
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.close, size: 14, color: Colors.white),
                                        SizedBox(width: 4),
                                        Text('Clear Image', style: TextStyle(color: Colors.white, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                            // Pick Local File Button Overlay
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.ink,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                onPressed: () async {
                                  try {
                                    FilePickerResult? result = await FilePicker.platform.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'],
                                      withData: true,
                                    );
                                    result ??= await FilePicker.platform.pickFiles(type: FileType.any, withData: true);

                                    if (result != null && result.files.isNotEmpty) {
                                      final file = result.files.first;
                                      Uint8List? bytes = file.bytes;
                                      String? safePath;
                                      if (!kIsWeb) {
                                        try {
                                          safePath = file.path;
                                        } catch (_) {}
                                        if (bytes == null && safePath != null && safePath.isNotEmpty) {
                                          bytes = await readFileBytes(safePath);
                                        }
                                      }
                                      setDialogState(() {
                                        pickedImageBytes = bytes;
                                        pickedImageName = file.name;
                                        pickedImagePath = safePath;
                                        urlCtrl.text = '';
                                      });
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('✓ Image loaded: ${file.name}')),
                                        );
                                      }
                                    }
                                  } catch (err) {
                                    debugPrint('File picker error: $err');
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Could not open file picker: $err. You can paste an image URL below!')),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.folder_open, size: 16),
                                label: const Text('Pick Image from PC'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Paste Image URL field
                      TextField(
                        controller: urlCtrl,
                        onChanged: (v) {
                          setDialogState(() {
                            pickedImageBytes = null;
                            pickedImagePath = null;
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'Or Paste Web Image URL (https://...)',
                          hintText: 'https://...',
                          prefixIcon: Icon(Icons.link, size: 18),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Dynamic Category Photo Presets (only categories present in menu_items or newly added)
                      if (categoryPresets.isNotEmpty) ...[
                        const Text('Quick Presets (Click to apply):', style: TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: categoryPresets.map((preset) {
                            return ActionChip(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              label: Text(preset['label']!, style: const TextStyle(fontSize: 11)),
                              onPressed: () {
                                final presetUrl = preset['url'] ?? '';
                                final presetCat = preset['name'] ?? '';
                                setDialogState(() {
                                  if (presetCat.isNotEmpty) {
                                    category = presetCat;
                                  }
                                  if (presetUrl.isNotEmpty) {
                                    pickedImageBytes = null;
                                    pickedImagePath = null;
                                    urlCtrl.text = presetUrl;
                                  }
                                });
                                if (presetUrl.isEmpty && ctx.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Selected "$presetCat". Add an image from PC or URL to save a photo for this category.'),
                                    ),
                                  );
                                }
                              },
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 14),

                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Dish Name'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey(category),
                              initialValue: availableDropdownCategories.any((c) => c.name == category)
                                  ? category
                                  : (availableDropdownCategories.isNotEmpty ? availableDropdownCategories.first.name : null),
                              decoration: const InputDecoration(labelText: 'Category'),
                              items: availableDropdownCategories
                                  .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => category = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Tooltip(
                              message: 'Add New Category',
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                  side: const BorderSide(color: AppTheme.orange),
                                  foregroundColor: AppTheme.orange,
                                ),
                                onPressed: () async {
                                  final newCatCtrl = TextEditingController();
                                  final newIconCtrl = TextEditingController(text: '🍽️');
                                  final addedCat = await showDialog<ItemCategory>(
                                    context: ctx,
                                    builder: (catCtx) => AlertDialog(
                                      title: const Text('Add New Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(
                                            controller: newCatCtrl,
                                            autofocus: true,
                                          decoration: const InputDecoration(
                                              labelText: 'Category Name',
                                              isDense: true,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          TextField(
                                            controller: newIconCtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Emoji Icon (optional)',
                                              isDense: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(catCtx),
                                          child: const Text('Cancel'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () {
                                            final name = newCatCtrl.text.trim();
                                            if (name.isEmpty || name.toLowerCase() == 'all') return;
                                            final icon = newIconCtrl.text.trim().isNotEmpty ? newIconCtrl.text.trim() : '🍽️';
                                            Navigator.pop(
                                              catCtx,
                                              ItemCategory(
                                                name: name,
                                                icon: icon,
                                                displayOrder: service.categories.length,
                                              ),
                                            );
                                          },
                                          child: const Text('Add'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (addedCat != null) {
                                    setDialogState(() {
                                      if (!availableDropdownCategories.any(
                                          (c) => c.name.trim().toLowerCase() == addedCat.name.trim().toLowerCase())) {
                                        availableDropdownCategories.add(addedCat);
                                      }
                                      if (!dialogAddedCategories.any(
                                          (c) => c.name.trim().toLowerCase() == addedCat.name.trim().toLowerCase())) {
                                        dialogAddedCategories.add(addedCat);
                                      }
                                      category = availableDropdownCategories
                                          .firstWhere(
                                            (c) => c.name.trim().toLowerCase() == addedCat.name.trim().toLowerCase(),
                                            orElse: () => addedCat,
                                          )
                                          .name;
                                    });
                                    await service.addCategory(addedCat);
                                  }
                                },
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('New', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: priceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Price (₹)'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 1,
                            child: TextField(
                              controller: emojiCtrl,
                              onChanged: (_) => setDialogState(() {}),
                              decoration: const InputDecoration(labelText: 'Emoji'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Optional Variants (Mini, Small, Medium, Large, etc.)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Variants / Sizes (Optional)',
                                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.ink),
                                      ),
                                      Text(
                                        'Leave empty if not needed, or select/add variants.',
                                        style: TextStyle(fontSize: 10.5, color: AppTheme.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () {
                                    setDialogState(() {
                                      variantRows.add((
                                        name: TextEditingController(),
                                        price: TextEditingController(text: priceCtrl.text.trim()),
                                      ));
                                    });
                                  },
                                  icon: const Icon(Icons.add, size: 15),
                                  label: const Text('Add Variant', style: TextStyle(fontSize: 11.5)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: quickVariantLabels.map((label) {
                                final alreadyAdded = variantRows.any(
                                  (r) => r.name.text.trim().toLowerCase() == label.toLowerCase(),
                                );
                                return FilterChip(
                                  label: Text(label, style: const TextStyle(fontSize: 11)),
                                  selected: alreadyAdded,
                                  selectedColor: AppTheme.orange.withValues(alpha: 0.16),
                                  checkmarkColor: AppTheme.orange,
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  onSelected: (selected) {
                                    setDialogState(() {
                                      if (selected && !alreadyAdded) {
                                        variantRows.add((
                                          name: TextEditingController(text: label),
                                          price: TextEditingController(text: priceCtrl.text.trim()),
                                        ));
                                      } else if (!selected) {
                                        variantRows.removeWhere(
                                          (r) => r.name.text.trim().toLowerCase() == label.toLowerCase(),
                                        );
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            if (variantRows.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ...variantRows.asMap().entries.map((entry) {
                                final i = entry.key;
                                final row = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: TextField(
                                          controller: row.name,
                                          onChanged: (_) => setDialogState(() {}),
                                          decoration: const InputDecoration(
                                            labelText: 'Variant (e.g. Small)',
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 2,
                                        child: TextField(
                                          controller: row.price,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          decoration: const InputDecoration(
                                            labelText: 'Price (₹)',
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close, size: 17, color: Colors.red),
                                        tooltip: 'Remove Variant',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          setDialogState(() {
                                            variantRows.removeAt(i);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        title: const Text('Show in Quick Items', style: TextStyle(fontSize: 13)),
                        value: isQuick,
                        onChanged: (v) => setDialogState(() => isQuick = v ?? false),
                      ),
                      CheckboxListTile(
                        title: const Text('Mark as Bestseller', style: TextStyle(fontSize: 13)),
                        value: isBestseller,
                        onChanged: (v) => setDialogState(() => isBestseller = v ?? false),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: isUploading
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final price = double.tryParse(priceCtrl.text) ?? 0.0;
                          if (name.isNotEmpty && price > 0) {
                            setDialogState(() => isUploading = true);
                            String finalImageUrl = urlCtrl.text.trim();

                            if (pickedImageBytes != null) {
                              finalImageUrl = await service.uploadProductImage(
                                pickedImageBytes!,
                                pickedImageName ?? 'dish.jpg',
                                localFilePath: pickedImagePath,
                              );
                              if (finalImageUrl.isEmpty && pickedImagePath != null) {
                                finalImageUrl = pickedImagePath!;
                              }
                            } else if (!kIsWeb && pickedImagePath != null && pickedImagePath!.isNotEmpty) {
                              final b = await readFileBytes(pickedImagePath);
                              if (b != null) {
                                finalImageUrl = await service.uploadProductImage(
                                  b,
                                  pickedImageName ?? 'dish.jpg',
                                  localFilePath: pickedImagePath,
                                );
                              } else {
                                finalImageUrl = pickedImagePath!;
                              }
                            } else if (urlCtrl.text.trim().isNotEmpty) {
                              finalImageUrl = urlCtrl.text.trim();
                            }

                            final parsedVariants = <ProductVariant>[];
                            for (final row in variantRows) {
                              final vName = row.name.text.trim();
                              final vPrice = double.tryParse(row.price.text.trim()) ?? price;
                              if (vName.isNotEmpty && vPrice > 0) {
                                parsedVariants.add(ProductVariant(name: vName, price: vPrice));
                              }
                            }

                            String? saveError;
                            if (isEdit) {
                              final updated = product.copyWith(
                                name: name,
                                category: category,
                                price: price,
                                emoji: emojiCtrl.text.trim(),
                                image: finalImageUrl,
                                isQuick: isQuick,
                                tag: isBestseller ? 'Bestseller' : '',
                                variants: parsedVariants,
                              );
                              saveError = await service.updateProduct(updated);
                            } else {
                              final nextId = service.products.isEmpty
                                  ? 1
                                  : service.products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1;
                              final newProd = Product(
                                id: nextId,
                                name: name,
                                category: category,
                                price: price,
                                emoji: emojiCtrl.text.trim(),
                                image: finalImageUrl,
                                isQuick: isQuick,
                                tag: isBestseller ? 'Bestseller' : '',
                                variants: parsedVariants,
                              );
                              saveError = await service.addProduct(newProd);
                            }
                            if (saveError != null) {
                              if (ctx.mounted) {
                                setDialogState(() => isUploading = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text('Failed to save to menu_items: $saveError'),
                                  ),
                                );
                              }
                            } else if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.success,
                                  content: Text('${isEdit ? "Updated" : "Added"} $name in Supabase menu_items!'),
                                ),
                              );
                            }
                          }
                        },
                  child: Text(isUploading ? 'Saving...' : (isEdit ? 'Update Dish' : 'Add Dish')),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
