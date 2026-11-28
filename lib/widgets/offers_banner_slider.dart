import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class OfferSlideItem {
  final String tag;
  final String title;
  final String subtitle;
  final String discountBadge;
  final String couponCode;
  final String imageUrl;
  final List<Color> gradientColors;

  const OfferSlideItem({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.discountBadge,
    required this.couponCode,
    required this.imageUrl,
    required this.gradientColors,
  });
}

class OffersBannerSlider extends StatefulWidget {
  final int autoSlideSeconds;
  final VoidCallback? onApplyCoupon;

  const OffersBannerSlider({
    super.key,
    this.autoSlideSeconds = 4,
    this.onApplyCoupon,
  });

  @override
  State<OffersBannerSlider> createState() => _OffersBannerSliderState();
}

class _OffersBannerSliderState extends State<OffersBannerSlider> {
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;
  bool _isHovered = false;

  final List<OfferSlideItem> _offers = const [
    OfferSlideItem(
      tag: "🔥 TODAY'S SPECIAL OFFER",
      title: "Flat 25% OFF Family Combo",
      subtitle: "Biryani Buckets, Starters & Family Platters with complimentary cold drinks.",
      discountBadge: "SAVE 25%",
      couponCode: "FAMILY25",
      imageUrl: "https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=1200&auto=format&fit=crop&q=80",
      gradientColors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
    ),
    OfferSlideItem(
      tag: "🍔 MEAL DEAL OF THE DAY",
      title: "Burger + Thickshake @ ₹280",
      subtitle: "Handcrafted crispy burgers paired with thick KitKat or Oreo thickshakes.",
      discountBadge: "SPECIAL COMBO",
      couponCode: "BURGERCOMBO",
      imageUrl: "https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=1200&auto=format&fit=crop&q=80",
      gradientColors: [Color(0xFF7C2D12), Color(0xFF9A3412), Color(0xFFC2410C)],
    ),
    OfferSlideItem(
      tag: "⚡ HAPPY HOURS (4 PM - 7 PM)",
      title: "Buy 1 Get 1 Free on Starters",
      subtitle: "Order any Veg or Chicken Manchurian & get Veg Spring Rolls absolutely free!",
      discountBadge: "BOGO FREE",
      couponCode: "BOGOSTARTER",
      imageUrl: "https://images.unsplash.com/photo-1585032226651-759b368d7246?w=1200&auto=format&fit=crop&q=80",
      gradientColors: [Color(0xFF14532D), Color(0xFF166534), Color(0xFF15803D)],
    ),
    OfferSlideItem(
      tag: "🍕 PIZZA CARNIVAL",
      title: "Any 2 Large Pizzas @ ₹499",
      subtitle: "Loaded with fresh mozzarella cheese, farm-fresh toppings, and herb seasoning.",
      discountBadge: "LIMITED TIME",
      couponCode: "PIZZA499",
      imageUrl: "https://images.unsplash.com/photo-1513104890138-7c749659a591?w=1200&auto=format&fit=crop&q=80",
      gradientColors: [Color(0xFF831843), Color(0xFF9D174D), Color(0xFFBE185D)],
    ),
    OfferSlideItem(
      tag: "🎉 FESTIVAL CELEBRATION",
      title: "Free Dessert on Bills Above ₹500",
      subtitle: "Enjoy complimentary chocolate fudge or ice cream sundae on your table bill.",
      discountBadge: "FREE DESSERT",
      couponCode: "SWEET500",
      imageUrl: "https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1200&auto=format&fit=crop&q=80",
      gradientColors: [Color(0xFF312E81), Color(0xFF3730A3), Color(0xFF4338CA)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoSlideTimer();
  }

  void _startAutoSlideTimer() {
    _timer?.cancel();
    if (widget.autoSlideSeconds <= 0) return;
    _timer = Timer.periodic(Duration(seconds: widget.autoSlideSeconds), (_) {
      if (!mounted || _isHovered) return;
      final nextPage = (_currentPage + 1) % _offers.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void didUpdateWidget(covariant OffersBannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoSlideSeconds != widget.autoSlideSeconds) {
      _startAutoSlideTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _applyCouponToPOS(String code) {
    widget.onApplyCoupon?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.success,
        content: Text('✓ Promo code $code selected.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 650;
        final bannerHeight = isMobile ? 132.0 : 156.0;

        return MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Container(
            height: bannerHeight,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  // Page View Slider
                  PageView.builder(
                    controller: _pageController,
                    itemCount: _offers.length,
                    onPageChanged: (idx) {
                      setState(() => _currentPage = idx);
                    },
                    itemBuilder: (context, index) {
                      final item = _offers[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          // Background Image with Fallback Color
                          Image.network(
                            item.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: item.gradientColors,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                          ),

                          // Dark Multi-Stop Gradient Overlay for perfect readability
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.88),
                                  Colors.black.withValues(alpha: 0.72),
                                  Colors.black.withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.45, 0.75, 1.0],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                            ),
                          ),

                          // Slide Content
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 14 : 22,
                              vertical: isMobile ? 10 : 14,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // Offer Tag Badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.orange,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          item.tag,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: isMobile ? 4 : 6),

                                      // Main Offer Title
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: isMobile ? 15 : 20,
                                          fontWeight: FontWeight.w800,
                                          height: 1.15,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),

                                      // Subtitle Description
                                      Text(
                                        item.subtitle,
                                        style: TextStyle(
                                          color: const Color(0xFFE2E8F0),
                                          fontSize: isMobile ? 11 : 12.5,
                                          height: 1.25,
                                        ),
                                        maxLines: isMobile ? 1 : 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: isMobile ? 6 : 8),

                                      // Action Row: Coupon Code & Apply Button
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.18),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: Colors.white38),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.local_offer, color: Color(0xFFFDE68A), size: 12),
                                                const SizedBox(width: 4),
                                                Text(
                                                  item.couponCode,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    fontFamily: 'monospace',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => _applyCouponToPOS(item.couponCode),
                                            borderRadius: BorderRadius.circular(6),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'Apply Offer',
                                                    style: TextStyle(
                                                      color: AppTheme.ink,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                  SizedBox(width: 3),
                                                  Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.orange),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Right-side Deal Graphic Badge on wider screens
                                if (!isMobile) ...[
                                  const SizedBox(width: 14),
                                  Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black.withValues(alpha: 0.35),
                                      border: Border.all(color: AppTheme.orange, width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.orange.withValues(alpha: 0.4),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.celebration, color: Color(0xFFFDE68A), size: 22),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.discountBadge,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  // Left Chevron Button
                  Positioned(
                    left: 6,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: InkWell(
                        onTap: () {
                          final prev = (_currentPage - 1 + _offers.length) % _offers.length;
                          _pageController.animateToPage(
                            prev,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chevron_left, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),

                  // Right Chevron Button
                  Positioned(
                    right: 6,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: InkWell(
                        onTap: () {
                          final next = (_currentPage + 1) % _offers.length;
                          _pageController.animateToPage(
                            next,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chevron_right, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Dots Indicator
                  Positioned(
                    bottom: 6,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_offers.length, (idx) {
                        final isActive = _currentPage == idx;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: isActive ? 20 : 6,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isActive ? AppTheme.orange : Colors.white54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
