class AppSettings {
  String restaurantName;
  String headerSideHeading;
  String phone;
  String address;
  String email;
  String gstin;
  String fssai;
  String receiptHeader;
  String receiptFooter;
  int receiptWidth; // 80 for 3-inch, 58 for 2-inch, 0 for PDF/Auto
  String receiptFontSize; // compact, standard, large
  String currencySymbol; // ₹, $, etc.
  double cgstRate;
  double sgstRate;
  bool enableGst;
  double defaultDiscount;
  int loyaltyOrderThreshold;
  bool enableLoyalty;
  String defaultOrderMode;
  String accentColor;
  String fontFamily;
  int tableCount;
  int billingGridColumns; // 0 for Auto, or 3, 4, 5, 6, 7, 8
  int menuGridColumns; // 0 for Auto, or 3, 4, 5, 6, 7, 8
  bool showOffersBanner;
  int bannerAutoSlideSeconds;
  bool showSystemStatus;
  bool showPhoneOnReceipt;
  bool showAddressOnReceipt;
  bool showTaxOnReceipt;
  bool showCustomerOnReceipt;
  bool autoPrintReceipt;
  String supabaseUrl;
  String supabaseAnonKey;
  String geminiApiKey;

  AppSettings({
    this.restaurantName = 'Sri Tabemashou',
    this.headerSideHeading = 'POS & BILLING SYSTEM',
    this.phone = '+91 88859 99948',
    this.address = 'Opp. Collector Office, Main Road',
    this.email = 'contact@sritabemashou.com',
    this.gstin = '',
    this.fssai = '',
    this.receiptHeader = 'Tax Invoice / Bill',
    this.receiptFooter = 'Thank You...!!! Visit Again...!!!',
    this.receiptWidth = 80,
    this.receiptFontSize = 'standard',
    this.currencySymbol = '₹',
    this.cgstRate = 2.5,
    this.sgstRate = 2.5,
    this.enableGst = true,
    this.defaultDiscount = 10.0,
    this.loyaltyOrderThreshold = 10,
    this.enableLoyalty = true,
    this.defaultOrderMode = 'Dine In',
    this.accentColor = '#ff6818',
    this.fontFamily = 'Poppins',
    this.tableCount = 8,
    this.billingGridColumns = 5,
    this.menuGridColumns = 5,
    this.showOffersBanner = true,
    this.bannerAutoSlideSeconds = 4,
    this.showSystemStatus = true,
    this.showPhoneOnReceipt = true,
    this.showAddressOnReceipt = true,
    this.showTaxOnReceipt = true,
    this.showCustomerOnReceipt = true,
    this.autoPrintReceipt = false,
    this.supabaseUrl = 'https://mbsfphrnhxkhmyfuwikf.supabase.co',
    this.supabaseAnonKey = 'sb_publishable_ytveWPkydtfsZ8n736IQOw_mIRjSlfK',
    this.geminiApiKey = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': 'main',
      'restaurant_name': restaurantName,
      'header_side_heading': headerSideHeading,
      'phone': phone,
      'address': address,
      'email': email,
      'gstin': gstin,
      'fssai': fssai,
      'receipt_header': receiptHeader,
      'receipt_footer': receiptFooter,
      'receipt_width': receiptWidth,
      'receipt_font_size': receiptFontSize,
      'currency_symbol': currencySymbol,
      'cgst_rate': cgstRate,
      'sgst_rate': sgstRate,
      'enable_gst': enableGst,
      'default_discount': defaultDiscount,
      'loyalty_threshold': loyaltyOrderThreshold,
      'enable_loyalty': enableLoyalty,
      'default_order_mode': defaultOrderMode,
      'accent_color': accentColor,
      'font_family': fontFamily,
      'table_count': tableCount,
      'billing_grid_columns': billingGridColumns,
      'menu_grid_columns': menuGridColumns,
      'show_offers_banner': showOffersBanner,
      'banner_auto_slide_seconds': bannerAutoSlideSeconds,
      'show_system_status': showSystemStatus,
      'show_phone_on_receipt': showPhoneOnReceipt,
      'show_address_on_receipt': showAddressOnReceipt,
      'show_tax_on_receipt': showTaxOnReceipt,
      'show_customer_on_receipt': showCustomerOnReceipt,
      'auto_print_receipt': autoPrintReceipt,
      'supabase_url': supabaseUrl,
      'supabase_anon_key': supabaseAnonKey,
      'gemini_api_key': geminiApiKey,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      restaurantName: map['restaurant_name'] ?? map['restaurant'] ?? 'Sri Tabemashou',
      headerSideHeading: map['header_side_heading'] ?? map['sideHeading'] ?? 'POS & BILLING SYSTEM',
      phone: map['phone'] ?? '+91 88859 99948',
      address: map['address'] ?? 'Opp. Collector Office, Main Road',
      email: map['email'] ?? 'contact@sritabemashou.com',
      gstin: map['gstin'] ?? '',
      fssai: map['fssai'] ?? '',
      receiptHeader: map['receipt_header'] ?? 'Tax Invoice / Bill',
      receiptFooter: map['receipt_footer'] ?? map['footer'] ?? 'Thank You...!!! Visit Again...!!!',
      receiptWidth: map['receipt_width'] ?? map['receiptWidth'] ?? 80,
      receiptFontSize: map['receipt_font_size'] ?? 'standard',
      currencySymbol: map['currency_symbol'] ?? '₹',
      cgstRate: (map['cgst_rate'] is num) ? (map['cgst_rate'] as num).toDouble() : (map['cgst'] is num) ? (map['cgst'] as num).toDouble() : 2.5,
      sgstRate: (map['sgst_rate'] is num) ? (map['sgst_rate'] as num).toDouble() : (map['sgst'] is num) ? (map['sgst'] as num).toDouble() : 2.5,
      enableGst: map['enable_gst'] ?? true,
      defaultDiscount: (map['default_discount'] is num) ? (map['default_discount'] as num).toDouble() : (map['discountRate'] is num) ? (map['discountRate'] as num).toDouble() : 10.0,
      loyaltyOrderThreshold: map['loyalty_threshold'] ?? map['loyaltyOrderThreshold'] ?? 10,
      enableLoyalty: map['enable_loyalty'] ?? true,
      defaultOrderMode: map['default_order_mode'] ?? map['defaultOrderMode'] ?? 'Dine In',
      accentColor: map['accent_color'] ?? map['accentColor'] ?? '#ff6818',
      fontFamily: map['font_family'] ?? map['fontFamily'] ?? 'Poppins',
      tableCount: map['table_count'] ?? map['tableCount'] ?? 8,
      billingGridColumns: map['billing_grid_columns'] != null
          ? (map['billing_grid_columns'] as num).toInt()
          : (map['billingGridColumns'] != null ? (map['billingGridColumns'] as num).toInt() : 5),
      menuGridColumns: map['menu_grid_columns'] != null
          ? (map['menu_grid_columns'] as num).toInt()
          : (map['menuGridColumns'] != null ? (map['menuGridColumns'] as num).toInt() : 5),
      showOffersBanner: map['show_offers_banner'] ?? map['showOffersBanner'] ?? true,
      bannerAutoSlideSeconds: map['banner_auto_slide_seconds'] != null
          ? (map['banner_auto_slide_seconds'] as num).toInt()
          : (map['bannerAutoSlideSeconds'] != null ? (map['bannerAutoSlideSeconds'] as num).toInt() : 4),
      showSystemStatus: map['show_system_status'] ?? true,
      showPhoneOnReceipt: map['show_phone_on_receipt'] ?? true,
      showAddressOnReceipt: map['show_address_on_receipt'] ?? true,
      showTaxOnReceipt: map['show_tax_on_receipt'] ?? true,
      showCustomerOnReceipt: map['show_customer_on_receipt'] ?? true,
      autoPrintReceipt: map['auto_print_receipt'] ?? false,
      supabaseUrl: map['supabase_url'] ?? 'https://mbsfphrnhxkhmyfuwikf.supabase.co',
      supabaseAnonKey: map['supabase_anon_key'] ?? 'sb_publishable_ytveWPkydtfsZ8n736IQOw_mIRjSlfK',
      geminiApiKey: map['gemini_api_key'] ?? map['geminiApiKey'] ?? '',
    );
  }
}
