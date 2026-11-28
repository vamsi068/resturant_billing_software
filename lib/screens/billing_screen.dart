import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../models/category.dart';
import '../services/supabase_service.dart';
import '../services/receipt_service.dart';
import '../widgets/dish_image.dart';
import '../widgets/offers_banner_slider.dart';
import '../theme/app_theme.dart';

class BillingScreen extends StatefulWidget {
  final String searchQuery;

  const BillingScreen({
    super.key,
    required this.searchQuery,
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _couponController = TextEditingController();
  final ScrollController _categoryScrollController = ScrollController();
  final ScrollController _tableScrollController = ScrollController();
  bool _showMobileCart = false;

  @override
  void initState() {
    super.initState();
    final service = SupabaseService();
    _nameController.text = service.customerName;
    _mobileController.text = service.customerMobile;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _couponController.dispose();
    _categoryScrollController.dispose();
    _tableScrollController.dispose();
    super.dispose();
  }

  void _scrollCategories(double offset) {
    if (_categoryScrollController.hasClients) {
      _categoryScrollController.animateTo(
        (_categoryScrollController.offset + offset).clamp(
          0.0,
          _categoryScrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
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
          (c) => c.name.trim().toLowerCase() == service.activeCategory.trim().toLowerCase(),
        )
            ? service.activeCategory
            : 'All';

        final query = widget.searchQuery.trim().toLowerCase();
        final filteredProducts = service.products.where((p) {
          final matchesCategory = effectiveCategory == 'All' ||
              p.category.trim().toLowerCase() == effectiveCategory.trim().toLowerCase();
          final matchesSearch = query.isEmpty || p.name.toLowerCase().contains(query);
          return query.isEmpty ? matchesCategory : matchesSearch;
        }).toList();

        final quickItems = service.products.where((p) => p.isQuick).toList();
        final recentOrders = service.orders.take(4).toList();
        final loyaltyState = service.getLoyaltyState(_mobileController.text);
        final availableCoupons = service.getAvailableCouponsForCustomer(_mobileController.text);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1050;

            // Dynamic Responsive Grid Sizing: 2 on Mobile, 3 on Tablet, 4-6 on Laptop/Web
            final catalogWidth = isDesktop ? constraints.maxWidth - 430 : constraints.maxWidth;
            int catalogColumns;
            if (catalogWidth < 500) {
              catalogColumns = 2;
            } else if (catalogWidth < 750) {
              catalogColumns = 3;
            } else if (catalogWidth < 1050) {
              catalogColumns = service.settings.billingGridColumns > 0
                  ? service.settings.billingGridColumns.clamp(3, 4)
                  : 4;
            } else {
              catalogColumns = service.settings.billingGridColumns > 0
                  ? service.settings.billingGridColumns.clamp(4, 7)
                  : 5;
            }

            // Calibrated Aspect Ratio to prevent image/text overflow at 5-6 columns
            double childAspectRatio = 0.84;
            if (catalogColumns >= 7) {
              childAspectRatio = 0.76;
            } else if (catalogColumns >= 6) {
              childAspectRatio = 0.79;
            } else if (catalogColumns >= 5) {
              childAspectRatio = 0.83;
            } else if (catalogColumns == 4) {
              childAspectRatio = 0.88;
            } else {
              childAspectRatio = 0.94;
            }

            return Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Catalog Panel
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Auto-Changing Day-to-Day Offers Advertisement Banner
                            if (service.settings.showOffersBanner)
                              OffersBannerSlider(
                                autoSlideSeconds: service.settings.bannerAutoSlideSeconds,
                              ),

                            // Category Slide Bar with Real Food Photos
                            Container(
                              height: 88,
                              decoration: BoxDecoration(
                                color: AppTheme.cardBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.line),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left, size: 20),
                                    onPressed: () => _scrollCategories(-200),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 28),
                                    tooltip: 'Slide Left',
                                  ),
                                  Expanded(
                                    child: ListView.separated(
                                      controller: _categoryScrollController,
                                      scrollDirection: Axis.horizontal,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: activeCats.length,
                                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                                      itemBuilder: (context, index) {
                                        final cat = activeCats[index];
                                        final isActive = effectiveCategory.trim().toLowerCase() == cat.name.trim().toLowerCase();

                                        return InkWell(
                                          onTap: () {
                                            setState(() {
                                              service.activeCategory = cat.name;
                                            });
                                          },
                                          borderRadius: BorderRadius.circular(10),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 150),
                                            width: 100,
                                            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 5),
                                            decoration: BoxDecoration(
                                              color: isActive ? AppTheme.orange : AppTheme.bg,
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: isActive ? AppTheme.orange : AppTheme.line,
                                              ),
                                              boxShadow: isActive
                                                  ? [BoxShadow(color: AppTheme.orange.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 2))]
                                                  : null,
                                            ),
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                _buildCategoryIcon(cat, isActive),
                                                const SizedBox(height: 4),
                                                Text(
                                                  cat.name,
                                                  style: TextStyle(
                                                    color: isActive ? Colors.white : AppTheme.ink,
                                                    fontSize: 11,
                                                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right, size: 20),
                                    onPressed: () => _scrollCategories(200),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 28),
                                    tooltip: 'Slide Right',
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Products Grid (Compact Card Size, Configurable 5-6 Columns)
                            if (filteredProducts.isEmpty)
                              Container(
                                height: 200,
                                alignment: Alignment.center,
                                child: const Text('No dishes found.', style: TextStyle(color: AppTheme.muted)),
                              )
                            else
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: catalogColumns,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: childAspectRatio,
                                ),
                                itemCount: filteredProducts.length,
                                itemBuilder: (context, index) {
                                  final product = filteredProducts[index];
                                  return _buildProductCard(service, product, currencyFormat);
                                },
                              ),

                            const SizedBox(height: 18),

                            // Bottom Panels: Quick Items & Recent Bills Side-by-Side
                            LayoutBuilder(
                              builder: (context, bottomBox) {
                                final wideEnough = bottomBox.maxWidth >= 700;
                                if (wideEnough) {
                                  return Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: _buildQuickItemsBox(service, quickItems, currencyFormat),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        flex: 2,
                                        child: _buildRecentBillsBox(service, recentOrders, currencyFormat),
                                      ),
                                    ],
                                  );
                                } else {
                                  return Column(
                                    children: [
                                      _buildQuickItemsBox(service, quickItems, currencyFormat),
                                      const SizedBox(height: 14),
                                      _buildRecentBillsBox(service, recentOrders, currencyFormat),
                                    ],
                                  );
                                }
                              },
                            ),

                            // Extra bottom padding for mobile view
                            if (!isDesktop) const SizedBox(height: 80),
                          ],
                        ),
                      ),
                    ),

                    // Right Side Desktop Checkout Panel
                    if (isDesktop)
                      Container(
                        width: 410,
                        margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                        child: _buildCheckoutPanel(service, loyaltyState, availableCoupons),
                      ),
                  ],
                ),

                // Responsive Mobile Floating Checkout Bar
                if (!isDesktop)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      height: 58,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.ink,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.shopping_cart, color: AppTheme.orange, size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    '${service.cart.length} items · ${currencyFormat.format(service.grandTotalRounded)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.orange,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () {
                              setState(() => _showMobileCart = true);
                            },
                            child: const Text('View Bill'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Full-Screen Mobile Checkout Modal
                if (!isDesktop && _showMobileCart)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 720),
                          child: Stack(
                            children: [
                              _buildCheckoutPanel(service, loyaltyState, availableCoupons),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () => setState(() => _showMobileCart = false),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  // Category Icon / Real Photographic Thumbnail
  Widget _buildCategoryIcon(ItemCategory cat, bool isActive) {
    if (cat.name == 'All') {
      return Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withValues(alpha: 0.25) : AppTheme.orange.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.grid_view_rounded,
          size: 18,
          color: isActive ? Colors.white : AppTheme.orange,
        ),
      );
    }

    final realUrl = cat.realImageUrl;
    if (realUrl.isNotEmpty) {
      return Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: isActive ? Colors.white : Colors.transparent, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipOval(
          child: Image.network(
            realUrl,
            width: 34,
            height: 34,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Center(
              child: Text(cat.icon, style: const TextStyle(fontSize: 18)),
            ),
          ),
        ),
      );
    }

    return Text(cat.icon, style: const TextStyle(fontSize: 20));
  }

  // Compact Modern Dish Card - Zero Overlap
  Widget _buildProductCard(SupabaseService service, Product product, NumberFormat currencyFormat) {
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
          // Dish Image / Real Photo
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DishImage(
                  product: product,
                  borderRadius: 9,
                  fit: BoxFit.cover,
                ),
                if (product.tag.isNotEmpty)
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
                        product.tag,
                        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppTheme.ink),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        currencyFormat.format(product.price),
                        style: const TextStyle(color: AppTheme.orange, fontWeight: FontWeight.w800, fontSize: 11.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => _handleProductAdd(context, service, product, currencyFormat),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 25,
                    height: 25,
                    decoration: const BoxDecoration(
                      color: AppTheme.orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleProductAdd(
    BuildContext context,
    SupabaseService service,
    Product product,
    NumberFormat currencyFormat,
  ) {
    if (product.variants.isEmpty) {
      service.addToCart(product);
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text('Select Variant — ${product.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: AppTheme.line),
                  ),
                  title: const Text('Regular', style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text(
                    currencyFormat.format(product.price),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orange),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    service.addToCart(product);
                  },
                ),
                const SizedBox(height: 8),
                ...product.variants.map((variant) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: const BorderSide(color: AppTheme.line),
                      ),
                      title: Text(variant.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: Text(
                        currencyFormat.format(variant.price),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orange),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        service.addToCart(product, variant: variant);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ],
        );
      },
    );
  }

  // Quick Items Shortcuts
  Widget _buildQuickItemsBox(SupabaseService service, List<Product> quickItems, NumberFormat currencyFormat) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              const Text(
                'Quick Items Shortcuts',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink),
              ),
              Text(
                '${quickItems.length} items',
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (quickItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No quick items set. Mark items as Quick in Menu Management.', style: TextStyle(color: AppTheme.muted, fontSize: 11)),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1.25,
              ),
              itemCount: quickItems.length,
              itemBuilder: (context, i) {
                final item = quickItems[i];
                return InkWell(
                  onTap: () => _handleProductAdd(context, service, item, currencyFormat),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(item.emoji, style: const TextStyle(fontSize: 18)),
                        const SizedBox(height: 2),
                        Text(
                          item.name,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 10),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          currencyFormat.format(item.price),
                          style: const TextStyle(color: AppTheme.orange, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // Recent Saved Bills (Placed Beside Quick Items)
  Widget _buildRecentBillsBox(SupabaseService service, List recentOrders, NumberFormat currencyFormat) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              const Text(
                'Recent Saved Bills',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink),
              ),
              const Icon(Icons.history, size: 16, color: AppTheme.muted),
            ],
          ),
          const SizedBox(height: 8),
          if (recentOrders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Saved bills will appear here.', style: TextStyle(color: AppTheme.muted, fontSize: 11)),
            )
          else
            ...recentOrders.map((o) {
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppTheme.line)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                        Text('${o.time} · ${o.mode}', style: const TextStyle(color: AppTheme.muted, fontSize: 9.5)),
                      ],
                    ),
                    Row(
                      children: [
                        Text(currencyFormat.format(o.total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.successBg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('PAID', style: TextStyle(color: AppTheme.success, fontSize: 8.5, fontWeight: FontWeight.bold)),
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
  }

  // Checkout Panel with Zero Overflow Cart, Sliding Table Bar, and Auto Coupons
  Widget _buildCheckoutPanel(
    SupabaseService service,
    Map<String, dynamic> loyaltyState,
    List<dynamic> availableCoupons,
  ) {
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹',
      decimalDigits: 2,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order Mode & Table Selection Sliding Strip
          Row(
            children: [
              Text(
                service.orderMode == 'Dine In' ? 'Table:' : 'Mode:',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ListView(
                    controller: _tableScrollController,
                    scrollDirection: Axis.horizontal,
                    children: [
                      // Direct / Quick Walk-In Button (Without Table Selection)
                      InkWell(
                        onTap: () => service.deselectTable(),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          margin: const EdgeInsets.only(right: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: service.selectedTable.isEmpty ? AppTheme.orange : AppTheme.bg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: service.selectedTable.isEmpty ? AppTheme.orange : AppTheme.line),
                          ),
                          child: Text(
                            'Quick / No Table',
                            style: TextStyle(
                              color: service.selectedTable.isEmpty ? Colors.white : AppTheme.ink,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ),
                      // Dynamic Table List with Occupied Status & Held Bill Amount
                      ...service.tables.map((t) {
                        final isSelected = service.selectedTable == t.name;
                        final occupied = service.isTableOccupied(t.name);
                        final heldCount = service.getTableItemsCount(t.name);
                        final heldTotal = service.getTableTotal(t.name);

                        return InkWell(
                          onTap: () {
                            if (isSelected) {
                              service.deselectTable();
                            } else {
                              service.selectTable(t.name);
                              _nameController.text = service.customerName;
                              _mobileController.text = service.customerMobile;
                            }
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            margin: const EdgeInsets.only(right: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.orange
                                  : (occupied ? const Color(0xFFFEF3C7) : AppTheme.bg),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.orange
                                    : (occupied ? const Color(0xFFF59E0B) : AppTheme.line),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  t.name,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : (occupied ? const Color(0xFFB45309) : AppTheme.ink),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                if (heldCount > 0) ...[
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: isSelected ? Colors.white24 : const Color(0xFFFDE68A),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '$heldCount · ₹${heldTotal.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected ? Colors.white : const Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Customer Name & Mobile
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  onChanged: (v) => service.setCustomerInfo(v, _mobileController.text),
                  style: const TextStyle(fontSize: 12),
                  decoration: const InputDecoration(
                    hintText: 'Customer Name',
                    prefixIcon: Icon(Icons.person_outline, size: 16, color: AppTheme.muted),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  onChanged: (v) {
                    service.setCustomerInfo(_nameController.text, v);
                    setState(() {
                      _nameController.text = service.customerName;
                    });
                  },
                  style: const TextStyle(fontSize: 12),
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: 'Mobile No.',
                    prefixIcon: Icon(Icons.phone_outlined, size: 16, color: AppTheme.muted),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                ),
              ),
            ],
          ),

          // Auto-suggested Coupons for Customer Mobile (Welcome 10%, Festival offers)
          if (availableCoupons.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 28,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: availableCoupons.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final c = availableCoupons[i];
                  final isApplied = service.appliedCouponCode == c.code;

                  return InkWell(
                    onTap: () {
                      _couponController.text = c.code;
                      service.applyCoupon(c.code);
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isApplied ? AppTheme.orange : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: isApplied ? AppTheme.orange : const Color(0xFFF59E0B)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_offer, size: 12, color: isApplied ? Colors.white : const Color(0xFFB45309)),
                          const SizedBox(width: 4),
                          Text(
                            '${c.code} (${c.discount.toStringAsFixed(0)}% OFF)',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isApplied ? Colors.white : const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // Loyalty Rewards Banner
          if (_mobileController.text.length == 10) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: loyaltyState['isEligible'] == true ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: loyaltyState['isEligible'] == true ? const Color(0xFFF59E0B) : const Color(0xFF93C5FD),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    loyaltyState['isEligible'] == true ? Icons.card_giftcard : Icons.loyalty,
                    size: 16,
                    color: loyaltyState['isEligible'] == true ? const Color(0xFFB45309) : const Color(0xFF1D4ED8),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      loyaltyState['isEligible'] == true
                          ? 'Free Reward Available: ${loyaltyState['favoriteProduct']?.name}'
                          : 'Customer Visits: ${loyaltyState['orderCount']} · ${loyaltyState['remaining']} orders to Free Gift!',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: loyaltyState['isEligible'] == true ? const Color(0xFFB45309) : const Color(0xFF1E40AF),
                      ),
                    ),
                  ),
                  if (loyaltyState['isEligible'] == true)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () {
                        final res = service.redeemLoyaltyReward();
                        if (res) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${loyaltyState['favoriteProduct']?.name} added as a FREE reward!')),
                          );
                        }
                      },
                      child: const Text('Redeem', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          // Cart Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: const BoxDecoration(
              color: AppTheme.topBarBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: const Row(
              children: [
                SizedBox(width: 32),
                Expanded(child: Text('Item', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                SizedBox(width: 72, child: Text('Qty', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                SizedBox(width: 58, child: Text('Total', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                SizedBox(width: 24),
              ],
            ),
          ),

          // Cart Items List (Redesigned - Zero Overflow)
          Expanded(
            child: service.cart.isEmpty
                ? Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.bg,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                    ),
                    child: const Text('Cart is empty.\nClick on any dish to add.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                    ),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: service.cart.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final cartItem = service.cart[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          child: Row(
                            children: [
                              // Real Food Photo Thumbnail
                              DishImage(
                                product: cartItem.product,
                                width: 28,
                                height: 28,
                                borderRadius: 5,
                              ),
                              const SizedBox(width: 8),

                              // Item Title & Unit Price
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cartItem.product.name,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      cartItem.isLoyaltyFree ? 'FREE GIFT' : currencyFormat.format(cartItem.unitPrice),
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w500,
                                        color: cartItem.isLoyaltyFree ? AppTheme.success : AppTheme.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Compact Stepper (Prevents Overflow)
                              SizedBox(
                                width: 72,
                                child: cartItem.isLoyaltyFree
                                    ? const Center(child: Text('x1', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)))
                                    : Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          _qtyButton(
                                            '-',
                                            () => service.updateCartQty(
                                              cartItem.product.id,
                                              -1,
                                              productName: cartItem.product.name,
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 4),
                                            child: Text('${cartItem.qty}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                                          ),
                                          _qtyButton(
                                            '+',
                                            () => service.updateCartQty(
                                              cartItem.product.id,
                                              1,
                                              productName: cartItem.product.name,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),

                              // Total Price Column
                              SizedBox(
                                width: 58,
                                child: Text(
                                  cartItem.isLoyaltyFree ? 'FREE' : currencyFormat.format(cartItem.totalPrice),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: cartItem.isLoyaltyFree ? AppTheme.success : AppTheme.ink,
                                  ),
                                ),
                              ),

                              // Delete Item Button
                              InkWell(
                                onTap: () => service.removeFromCart(
                                  cartItem.product.id,
                                  isLoyaltyFree: cartItem.isLoyaltyFree,
                                  productName: cartItem.product.name,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.only(left: 6),
                                  child: Icon(Icons.close, color: Colors.red, size: 16),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),

          const SizedBox(height: 8),

          // Coupon Code Input Line
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: TextField(
                    controller: _couponController,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      hintText: service.appliedCouponCode != null ? 'Applied: ${service.appliedCouponCode}' : 'Promo / Coupon code',
                      prefixIcon: const Icon(Icons.local_offer_outlined, size: 15, color: AppTheme.muted),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (service.appliedCouponCode != null)
                TextButton(
                  onPressed: () {
                    service.removeCoupon();
                    _couponController.clear();
                  },
                  child: const Text('Remove', style: TextStyle(color: Colors.red, fontSize: 11)),
                )
              else
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  onPressed: () {
                    final code = _couponController.text.trim();
                    if (code.isNotEmpty) {
                      final ok = service.applyCoupon(code);
                      if (ok) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Coupon $code applied!')));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid coupon or minimum order not met.')));
                      }
                    }
                  },
                  child: const Text('Apply', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),

          const SizedBox(height: 6),

          // Subtotal, Discount & Taxes
          _totalRow('Subtotal', currencyFormat.format(service.subtotal)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text('Discount', style: TextStyle(color: AppTheme.muted, fontSize: 11.5)),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => _showDiscountDialog(context, service),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.successBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${service.discountRate.toStringAsFixed(0)}% ✎',
                          style: const TextStyle(color: AppTheme.success, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
                Text('-${currencyFormat.format(service.discountAmount)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          _totalRow('CGST (${service.settings.cgstRate}%)', currencyFormat.format(service.cgstAmount)),
          _totalRow('SGST (${service.settings.sgstRate}%)', currencyFormat.format(service.sgstAmount)),

          const SizedBox(height: 6),

          // Grand Total Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.totalBoxBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFFD89E)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink),
                ),
                Text(
                  currencyFormat.format(service.grandTotalRounded),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFFD9480F)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Action Buttons: Clear, KOT Print, Save & Print, WhatsApp
          Row(
            children: [
              // Clear
              Expanded(
                flex: 2,
                child: _actionBtn(
                  icon: Icons.clear_all,
                  label: 'Clear',
                  bgColor: const Color(0xFFF0F1F3),
                  textColor: AppTheme.ink,
                  onTap: () {
                    if (service.cart.isNotEmpty) {
                      service.clearCart();
                    }
                  },
                ),
              ),
              const SizedBox(width: 5),
              // KOT Print
              Expanded(
                flex: 3,
                child: _actionBtn(
                  icon: Icons.receipt,
                  label: 'KOT Print',
                  bgColor: const Color(0xFFD9EDFF),
                  textColor: const Color(0xFF134477),
                  onTap: () {
                    if (service.cart.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add items first.')));
                      return;
                    }
                    ReceiptService.printKot(
                      service.orderMode,
                      service.selectedTable,
                      service.cart,
                      _nameController.text,
                    );
                  },
                ),
              ),
              const SizedBox(width: 5),
              // Save & Print
              Expanded(
                flex: 4,
                child: _actionBtn(
                  icon: Icons.print,
                  label: 'Save & Print',
                  bgColor: AppTheme.orange,
                  textColor: Colors.white,
                  onTap: () async {
                    if (service.cart.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cart is empty. Add items to bill.')));
                      return;
                    }
                    final order = await service.saveBill();
                    if (order != null && mounted) {
                      _nameController.clear();
                      _mobileController.clear();
                      setState(() => _showMobileCart = false);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bill ${order.id} saved & synced to Supabase!')));
                      ReceiptService.printReceipt(order, service.settings);
                    }
                  },
                ),
              ),
              const SizedBox(width: 5),
              // WhatsApp Bill
              Expanded(
                flex: 3,
                child: _actionBtn(
                  icon: Icons.send_rounded,
                  label: 'WhatsApp',
                  bgColor: AppTheme.whatsappGreen,
                  textColor: Colors.white,
                  onTap: () {
                    final lastBill = service.lastSavedBill;
                    if (lastBill == null) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please save the bill first, then send it via WhatsApp.')));
                      return;
                    }
                    ReceiptService.shareWhatsAppBill(lastBill, service.settings, context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 18,
        height: 18,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.bg,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }

  Widget _totalRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 11.5)),
          Text(value, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.ink)),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 16),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 10),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showDiscountDialog(BuildContext context, SupabaseService service) {
    final controller = TextEditingController(text: service.discountRate.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set Discount %', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Discount Percentage (0 - 100)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final rate = double.tryParse(controller.text) ?? service.discountRate;
                service.setDiscountRate(rate);
                Navigator.pop(context);
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }
}
