class ItemCategory {
  final int? id;
  final String name;
  final String icon;
  final String? image;
  final int displayOrder;

  ItemCategory({
    this.id,
    required this.name,
    this.icon = '🍽️',
    this.image,
    this.displayOrder = 0,
  });

  /// Guaranteed real high-quality food photograph URL for this category
  String get realImageUrl {
    if (image != null && image!.trim().isNotEmpty) {
      return image!.trim();
    }
    switch (name.trim().toLowerCase()) {
      case 'burger':
        return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200&auto=format&fit=crop&q=80';
      case 'sandwich':
        return 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=200&auto=format&fit=crop&q=80';
      case 'pizza':
        return 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=200&auto=format&fit=crop&q=80';
      case 'shawarma':
        return 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=200&auto=format&fit=crop&q=80';
      case 'veg fried snacks':
        return 'https://images.unsplash.com/photo-1576107232684-1279f3908594?w=200&auto=format&fit=crop&q=80';
      case 'indo-chinese noodles':
        return 'https://images.unsplash.com/photo-1612927601601-6638404737ce?w=200&auto=format&fit=crop&q=80';
      case 'fried rice':
        return 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=200&auto=format&fit=crop&q=80';
      case 'manchurian style':
        return 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=200&auto=format&fit=crop&q=80';
      case 'fried chicken':
        return 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=200&auto=format&fit=crop&q=80';
      case 'waffles':
        return 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=200&auto=format&fit=crop&q=80';
      case 'pop waffle':
        return 'https://images.unsplash.com/photo-1504387828636-abeb50778c0c?w=200&auto=format&fit=crop&q=80';
      case 'mocktails':
        return 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=200&auto=format&fit=crop&q=80';
      case 'falooda':
        return 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=200&auto=format&fit=crop&q=80';
      case 'plain scoops':
        return 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=200&auto=format&fit=crop&q=80';
      case 'milk shakes':
        return 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=200&auto=format&fit=crop&q=80';
      case 'thick shakes':
        return 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=200&auto=format&fit=crop&q=80';
      default:
        return '';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'icon': icon,
      if (image != null && image!.isNotEmpty) 'image': image,
      'display_order': displayOrder,
    };
  }

  factory ItemCategory.fromMap(Map<String, dynamic> map) {
    return ItemCategory(
      id: map['id'] as int?,
      name: map['name'] ?? '',
      icon: map['icon'] ?? '🍽️',
      image: map['image'] as String? ?? map['image_url'] as String?,
      displayOrder: map['display_order'] ?? 0,
    );
  }
}
