import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_settings.dart';
import '../models/staff_member.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _selectedCategory; // null = Show 3x3 category cards grid

  late TextEditingController _nameCtrl;
  late TextEditingController _sideHeadingCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _gstinCtrl;
  late TextEditingController _fssaiCtrl;
  late TextEditingController _headerCtrl;
  late TextEditingController _footerCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _cgstCtrl;
  late TextEditingController _sgstCtrl;
  late TextEditingController _discountCtrl;
  late TextEditingController _loyaltyThresholdCtrl;
  late TextEditingController _accentColorCtrl;
  late TextEditingController _tableCountCtrl;
  late TextEditingController _supabaseUrlCtrl;
  late TextEditingController _supabaseKeyCtrl;
  late TextEditingController _geminiKeyCtrl;

  late int _receiptWidth;
  late String _receiptFontSize;
  late String _defaultOrderMode;
  late int _billingGridColumns;
  late int _menuGridColumns;
  late String _selectedFontFamily;
  late bool _showOffersBanner;
  late int _bannerAutoSlideSeconds;
  late bool _enableGst;
  late bool _enableLoyalty;
  late bool _showPhoneOnReceipt;
  late bool _showAddressOnReceipt;
  late bool _showTaxOnReceipt;
  late bool _showCustomerOnReceipt;
  late bool _autoPrintReceipt;

  final List<Map<String, dynamic>> _colorPresets = [
    {'name': 'Sri Orange', 'hex': '#ff6818', 'color': const Color(0xFFFF6818)},
    {'name': 'Emerald Green', 'hex': '#10b981', 'color': const Color(0xFF10B981)},
    {'name': 'Ocean Blue', 'hex': '#2563eb', 'color': const Color(0xFF2563EB)},
    {'name': 'Crimson Red', 'hex': '#e11d48', 'color': const Color(0xFFE11D48)},
    {'name': 'Royal Purple', 'hex': '#8b5cf6', 'color': const Color(0xFF8B5CF6)},
    {'name': 'Dark Slate', 'hex': '#1e293b', 'color': const Color(0xFF1E293B)},
  ];

  @override
  void initState() {
    super.initState();
    final s = SupabaseService().settings;
    _nameCtrl = TextEditingController(text: s.restaurantName);
    _sideHeadingCtrl = TextEditingController(text: s.headerSideHeading);
    _phoneCtrl = TextEditingController(text: s.phone);
    _addressCtrl = TextEditingController(text: s.address);
    _emailCtrl = TextEditingController(text: s.email);
    _gstinCtrl = TextEditingController(text: s.gstin);
    _fssaiCtrl = TextEditingController(text: s.fssai);
    _headerCtrl = TextEditingController(text: s.receiptHeader);
    _footerCtrl = TextEditingController(text: s.receiptFooter);
    _currencyCtrl = TextEditingController(text: s.currencySymbol);
    _cgstCtrl = TextEditingController(text: s.cgstRate.toString());
    _sgstCtrl = TextEditingController(text: s.sgstRate.toString());
    _discountCtrl = TextEditingController(text: s.defaultDiscount.toString());
    _loyaltyThresholdCtrl = TextEditingController(text: s.loyaltyOrderThreshold.toString());
    _accentColorCtrl = TextEditingController(text: s.accentColor);
    _tableCountCtrl = TextEditingController(text: s.tableCount.toString());
    _supabaseUrlCtrl = TextEditingController(text: s.supabaseUrl);
    _supabaseKeyCtrl = TextEditingController(text: s.supabaseAnonKey);
    _geminiKeyCtrl = TextEditingController(text: s.geminiApiKey);

    _receiptWidth = s.receiptWidth;
    _receiptFontSize = s.receiptFontSize;
    _defaultOrderMode = s.defaultOrderMode;
    _billingGridColumns = s.billingGridColumns;
    _menuGridColumns = s.menuGridColumns;
    _selectedFontFamily = s.fontFamily;
    _showOffersBanner = s.showOffersBanner;
    _bannerAutoSlideSeconds = s.bannerAutoSlideSeconds;
    _enableGst = s.enableGst;
    _enableLoyalty = s.enableLoyalty;
    _showPhoneOnReceipt = s.showPhoneOnReceipt;
    _showAddressOnReceipt = s.showAddressOnReceipt;
    _showTaxOnReceipt = s.showTaxOnReceipt;
    _showCustomerOnReceipt = s.showCustomerOnReceipt;
    _autoPrintReceipt = s.autoPrintReceipt;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _sideHeadingCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _gstinCtrl.dispose();
    _fssaiCtrl.dispose();
    _headerCtrl.dispose();
    _footerCtrl.dispose();
    _currencyCtrl.dispose();
    _cgstCtrl.dispose();
    _sgstCtrl.dispose();
    _discountCtrl.dispose();
    _loyaltyThresholdCtrl.dispose();
    _accentColorCtrl.dispose();
    _tableCountCtrl.dispose();
    _supabaseUrlCtrl.dispose();
    _supabaseKeyCtrl.dispose();
    _geminiKeyCtrl.dispose();
    super.dispose();
  }

  void _saveSettings(SupabaseService service) {
    final updated = AppSettings(
      restaurantName: _nameCtrl.text.trim(),
      headerSideHeading: _sideHeadingCtrl.text.trim().isEmpty ? 'POS & BILLING SYSTEM' : _sideHeadingCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      gstin: _gstinCtrl.text.trim(),
      fssai: _fssaiCtrl.text.trim(),
      receiptHeader: _headerCtrl.text.trim(),
      receiptFooter: _footerCtrl.text.trim(),
      receiptWidth: _receiptWidth,
      receiptFontSize: _receiptFontSize,
      currencySymbol: _currencyCtrl.text.trim().isEmpty ? '₹' : _currencyCtrl.text.trim(),
      cgstRate: double.tryParse(_cgstCtrl.text) ?? 2.5,
      sgstRate: double.tryParse(_sgstCtrl.text) ?? 2.5,
      enableGst: _enableGst,
      defaultDiscount: double.tryParse(_discountCtrl.text) ?? 10.0,
      loyaltyOrderThreshold: int.tryParse(_loyaltyThresholdCtrl.text) ?? 10,
      enableLoyalty: _enableLoyalty,
      defaultOrderMode: _defaultOrderMode,
      accentColor: _accentColorCtrl.text.trim().isEmpty ? '#ff6818' : _accentColorCtrl.text.trim(),
      tableCount: int.tryParse(_tableCountCtrl.text) ?? 8,
      billingGridColumns: _billingGridColumns,
      menuGridColumns: _menuGridColumns,
      fontFamily: _selectedFontFamily,
      showOffersBanner: _showOffersBanner,
      bannerAutoSlideSeconds: _bannerAutoSlideSeconds,
      showPhoneOnReceipt: _showPhoneOnReceipt,
      showAddressOnReceipt: _showAddressOnReceipt,
      showTaxOnReceipt: _showTaxOnReceipt,
      showCustomerOnReceipt: _showCustomerOnReceipt,
      autoPrintReceipt: _autoPrintReceipt,
      supabaseUrl: _supabaseUrlCtrl.text.trim(),
      supabaseAnonKey: _supabaseKeyCtrl.text.trim(),
      geminiApiKey: _geminiKeyCtrl.text.trim(),
    );

    service.saveSettings(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✓ All POS settings saved and synced successfully!'), backgroundColor: Color(0xFF10B981)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        if (_selectedCategory != null) {
          return _buildCategoryDetailView(service);
        }

        // Show Top-Level 3x3 Settings Category Grid
        return _buildCategoryGridView();
      },
    );
  }

  // -----------------------------------------------------------------
  // 3x3 Settings Category Grid View (matching reference screenshot)
  // -----------------------------------------------------------------
  Widget _buildCategoryGridView() {
    final categories = [
      {'title': 'Restaurant Details', 'subtitle': 'Name, address, contact', 'icon': Icons.crop_square_outlined},
      {'title': 'Users & Roles', 'subtitle': 'Staff access & permissions', 'icon': Icons.person_pin_outlined},
      {'title': 'Bill & Invoice', 'subtitle': 'Logo, footer, tax (GST)', 'icon': Icons.article_outlined},
      {'title': 'Taxes & Charges', 'subtitle': 'GST, service charge', 'icon': Icons.balance_outlined},
      {'title': 'Payment Methods', 'subtitle': 'Cash, UPI, Card, Wallet', 'icon': Icons.crop_square_outlined},
      {'title': 'Delivery Settings', 'subtitle': 'Zones, charges, timing', 'icon': Icons.eco_outlined},
      {'title': 'Table Settings', 'subtitle': 'Table layout & numbering', 'icon': Icons.grid_view_outlined},
      {'title': 'Theme & Branding', 'subtitle': 'Colors, logo, fonts', 'icon': Icons.tonality_outlined},
      {'title': 'Backup & Restore', 'subtitle': 'Data export & recovery', 'icon': Icons.sync_outlined},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Text(
            'Settings',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'Configure your restaurant system',
            style: TextStyle(fontSize: 13, color: AppTheme.muted),
          ),

          const SizedBox(height: 24),

          // 3x3 Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              int crossAxisCount = 3;
              if (w < 650) {
                crossAxisCount = 1;
              } else if (w < 950) {
                crossAxisCount = 2;
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: crossAxisCount == 1 ? 2.6 : 1.9,
                ),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedCategory = cat['title'] as String;
                      });
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                        boxShadow: const [
                          BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(cat['icon'] as IconData, size: 24, color: const Color(0xFFE11D48)),
                          const SizedBox(height: 10),
                          Text(
                            cat['title'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppTheme.ink),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            cat['subtitle'] as String,
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),

          const SizedBox(height: 36),

          // Footer
          const Center(
            child: Text(
              '© 2026 Sri Tabemashou - Restaurant Management System',
              style: TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------
  // Category Detail Configuration View
  // -----------------------------------------------------------------
  Widget _buildCategoryDetailView(SupabaseService service) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumb Navigation Row
          Row(
            children: [
              InkWell(
                onTap: () => setState(() => _selectedCategory = null),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.arrow_back, size: 18, color: Color(0xFFE11D48)),
                      SizedBox(width: 6),
                      Text('Back to Settings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFE11D48))),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => _saveSettings(service),
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Save Settings', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            _selectedCategory!,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ink),
          ),
          const SizedBox(height: 16),

          // Specific Category Form
          _buildCategoryForm(service),

          const SizedBox(height: 30),

          // Footer
          const Center(
            child: Text(
              '© 2026 Sri Tabemashou - Restaurant Management System',
              style: TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildCategoryForm(SupabaseService service) {
    switch (_selectedCategory) {
      case 'Restaurant Details':
        return _buildRestaurantDetailsCard();
      case 'Users & Roles':
        return _buildUsersAndRolesCard(service);
      case 'Bill & Invoice':
        return _buildBillAndInvoiceCard();
      case 'Taxes & Charges':
        return _buildTaxesAndChargesCard();
      case 'Payment Methods':
        return _buildPaymentMethodsCard();
      case 'Delivery Settings':
        return _buildDeliverySettingsCard();
      case 'Table Settings':
        return _buildTableSettingsCard();
      case 'Theme & Branding':
        return _buildThemeAndBrandingCard(service);
      case 'Backup & Restore':
        return _buildBackupAndRestoreCard(service);
      default:
        return _buildRestaurantDetailsCard();
    }
  }

  // 1. Restaurant Details
  Widget _buildRestaurantDetailsCard() {
    return _formCard(
      title: 'Restaurant Information',
      child: Column(
        children: [
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Restaurant Display Name', prefixIcon: Icon(Icons.storefront_outlined))),
          const SizedBox(height: 12),
          TextField(controller: _sideHeadingCtrl, decoration: const InputDecoration(labelText: 'Header Subtitle / Tagline', prefixIcon: Icon(Icons.subtitles_outlined))),
          const SizedBox(height: 12),
          TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined))),
          const SizedBox(height: 12),
          TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Contact Email', prefixIcon: Icon(Icons.mail_outline))),
          const SizedBox(height: 12),
          TextField(controller: _addressCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Physical Restaurant Address', prefixIcon: Icon(Icons.location_on_outlined))),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TextField(controller: _gstinCtrl, decoration: const InputDecoration(labelText: 'GSTIN Number'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _fssaiCtrl, decoration: const InputDecoration(labelText: 'FSSAI License No.'))),
            ],
          ),
        ],
      ),
    );
  }

  // 2. Users & Roles
  Widget _buildUsersAndRolesCard(SupabaseService service) {
    final admin = service.currentStaff?.isAdmin == true
        ? service.currentStaff!
        : service.staff.firstWhere(
            (s) => s.isAdmin,
            orElse: () => StaffMember(name: 'Admin'),
          );
    final adminEmailCtrl = TextEditingController(text: admin.email);
    final adminPassCtrl = TextEditingController();

    return _formCard(
      title: 'Admin Access & Authentication',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Signed In: ${service.currentStaff?.name ?? "Admin"} (${service.currentStaff?.role ?? "Admin"})',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF047857)),
          ),
          const SizedBox(height: 14),
          const Text('Update Administrator Login Email & Password:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(
            controller: adminEmailCtrl,
            decoration: const InputDecoration(labelText: 'Admin Email', prefixIcon: Icon(Icons.email_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: adminPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New Admin Password (leave blank to keep current)', prefixIcon: Icon(Icons.lock_outline)),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () async {
              final err = await service.updateAdminCredentials(
                email: adminEmailCtrl.text.trim(),
                password: adminPassCtrl.text.trim().isNotEmpty ? adminPassCtrl.text.trim() : null,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: err == null ? AppTheme.success : Colors.red,
                    content: Text(err ?? 'Admin credentials updated!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Save Admin Credentials'),
          ),
          const SizedBox(height: 16),
          const Text('Staff emails, passwords, and screen access can be managed in Staff Management.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        ],
      ),
    );
  }

  // 3. Bill & Invoice
  Widget _buildBillAndInvoiceCard() {
    return _formCard(
      title: 'Bill & Receipt Formatting',
      child: Column(
        children: [
          TextField(controller: _currencyCtrl, decoration: const InputDecoration(labelText: 'Currency Symbol (e.g. ₹, \$, AED)')),
          const SizedBox(height: 12),
          TextField(controller: _headerCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Receipt Header Message (e.g. Welcome to Sri Tabemashou)')),
          const SizedBox(height: 12),
          TextField(controller: _footerCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Receipt Footer Thank You Message')),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: [58, 80].contains(_receiptWidth) ? _receiptWidth : 80,
            decoration: const InputDecoration(labelText: 'Thermal Paper Width'),
            items: const [
              DropdownMenuItem(value: 58, child: Text('58mm (Compact Mobile POS Printer)')),
              DropdownMenuItem(value: 80, child: Text('80mm (Standard Desktop POS Receipt)')),
            ],
            onChanged: (val) => setState(() => _receiptWidth = val!),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            title: const Text('Auto-print Receipt on Order Confirmation'),
            value: _autoPrintReceipt,
            activeThumbColor: const Color(0xFFE11D48),
            onChanged: (val) => setState(() => _autoPrintReceipt = val),
          ),
          SwitchListTile(
            title: const Text('Show Customer Details on Printed Bill'),
            value: _showCustomerOnReceipt,
            activeThumbColor: const Color(0xFFE11D48),
            onChanged: (val) => setState(() => _showCustomerOnReceipt = val),
          ),
        ],
      ),
    );
  }

  // 4. Taxes & Charges
  Widget _buildTaxesAndChargesCard() {
    return _formCard(
      title: 'Taxes, Discounts & Loyalty Thresholds',
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Enable GST Calculation on Bills'),
            subtitle: const Text('Applies CGST and SGST equally on subtotal'),
            value: _enableGst,
            activeThumbColor: const Color(0xFFE11D48),
            onChanged: (val) => setState(() => _enableGst = val),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: _cgstCtrl, decoration: const InputDecoration(labelText: 'CGST Rate (%)'), keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _sgstCtrl, decoration: const InputDecoration(labelText: 'SGST Rate (%)'), keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 14),
          TextField(controller: _discountCtrl, decoration: const InputDecoration(labelText: 'Default Discount Rate (%)'), keyboardType: TextInputType.number),
          const SizedBox(height: 14),
          TextField(controller: _loyaltyThresholdCtrl, decoration: const InputDecoration(labelText: 'Loyalty Free Item Milestone (Every X Orders)'), keyboardType: TextInputType.number),
        ],
      ),
    );
  }

  // 5. Payment Methods
  Widget _buildPaymentMethodsCard() {
    return _formCard(
      title: 'Accepted Payment Channels',
      child: Column(
        children: [
          CheckboxListTile(value: true, onChanged: (_) {}, title: const Text('Cash at Counter / Cash on Delivery')),
          CheckboxListTile(value: true, onChanged: (_) {}, title: const Text('UPI / Dynamic QR Code (GPay, PhonePe, Paytm)')),
          CheckboxListTile(value: true, onChanged: (_) {}, title: const Text('Credit & Debit Card (POS Terminal / Swipe)')),
          CheckboxListTile(value: true, onChanged: (_) {}, title: const Text('Online Wallet & Split Bills')),
        ],
      ),
    );
  }

  // 6. Delivery Settings
  Widget _buildDeliverySettingsCard() {
    return _formCard(
      title: 'Dining & Delivery Modes',
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: ['Dine In', 'Takeaway', 'Delivery'].contains(_defaultOrderMode) ? _defaultOrderMode : 'Dine In',
            decoration: const InputDecoration(labelText: 'Default POS Order Mode'),
            items: const [
              DropdownMenuItem(value: 'Dine In', child: Text('Dine In')),
              DropdownMenuItem(value: 'Takeaway', child: Text('Takeaway')),
              DropdownMenuItem(value: 'Delivery', child: Text('Delivery')),
            ],
            onChanged: (val) => setState(() => _defaultOrderMode = val!),
          ),
          const SizedBox(height: 16),
          const TextField(
            decoration: InputDecoration(labelText: 'Default Delivery Fee (₹)', hintText: '0 for free delivery'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(labelText: 'Packaging Charges (Takeaway / Delivery)', hintText: '₹ 15'),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }

  // 7. Table Settings
  Widget _buildTableSettingsCard() {
    return _formCard(
      title: 'Dining Tables & Grid View Configurations',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(controller: _tableCountCtrl, decoration: const InputDecoration(labelText: 'Total Number of Dining Tables'), keyboardType: TextInputType.number),
          const SizedBox(height: 18),
          const Text('Custom Grid Columns (Rows and Columns Option in POS):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: [3, 4, 5, 6, 7, 8].contains(_billingGridColumns) ? _billingGridColumns : 5,
                  decoration: const InputDecoration(labelText: 'Billing Page Columns'),
                  items: [3, 4, 5, 6, 7, 8].map((c) => DropdownMenuItem(value: c, child: Text('$c Columns'))).toList(),
                  onChanged: (val) => setState(() => _billingGridColumns = val!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: [3, 4, 5, 6, 7, 8].contains(_menuGridColumns) ? _menuGridColumns : 5,
                  decoration: const InputDecoration(labelText: 'Menu Page Columns'),
                  items: [3, 4, 5, 6, 7, 8].map((c) => DropdownMenuItem(value: c, child: Text('$c Columns'))).toList(),
                  onChanged: (val) => setState(() => _menuGridColumns = val!),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 8. Theme & Branding
  Widget _buildThemeAndBrandingCard(SupabaseService service) {
    final availableFonts = [
      'Poppins', 'Inter', 'Roboto', 'Montserrat', 'Lato', 'Open Sans', 'Nunito', 'Raleway', 'Playfair Display', 'Merriweather', 'Oswald',
    ];

    return _formCard(
      title: 'Theme, Typography & Daily Offers Banner',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Primary Accent Color:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _colorPresets.map((p) {
              final isSelected = _accentColorCtrl.text.toLowerCase() == (p['hex'] as String).toLowerCase();
              return InkWell(
                onTap: () => setState(() => _accentColorCtrl.text = p['hex'] as String),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? (p['color'] as Color).withValues(alpha: 0.15) : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isSelected ? (p['color'] as Color) : AppTheme.line, width: isSelected ? 2 : 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 16, height: 16, decoration: BoxDecoration(color: p['color'] as Color, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(p['name'] as String, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          const Text('Typography & Page Text Fonts:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: availableFonts.contains(_selectedFontFamily) ? _selectedFontFamily : availableFonts.first,
            decoration: const InputDecoration(labelText: 'Select Global App Font'),
            items: availableFonts.map((font) => DropdownMenuItem(value: font, child: Text(font, style: GoogleFonts.getFont(font)))).toList(),
            onChanged: (val) => setState(() => _selectedFontFamily = val!),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          const Text('Day-to-Day Offers & Advertisement Banner:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          SwitchListTile(
            title: const Text('Show Auto-Sliding Advertisement Banner in Billing Screen'),
            value: _showOffersBanner,
            activeThumbColor: const Color(0xFFE11D48),
            onChanged: (val) => setState(() => _showOffersBanner = val),
          ),
          if (_showOffersBanner) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: [3, 4, 5, 8, 12].contains(_bannerAutoSlideSeconds) ? _bannerAutoSlideSeconds : 4,
              decoration: const InputDecoration(labelText: 'Auto-Slide Interval'),
              items: const [
                DropdownMenuItem(value: 3, child: Text('Every 3 Seconds')),
                DropdownMenuItem(value: 4, child: Text('Every 4 Seconds (Default)')),
                DropdownMenuItem(value: 5, child: Text('Every 5 Seconds (Recommended)')),
                DropdownMenuItem(value: 8, child: Text('Every 8 Seconds')),
                DropdownMenuItem(value: 12, child: Text('Every 12 Seconds')),
              ],
              onChanged: (val) => setState(() => _bannerAutoSlideSeconds = val!),
            ),
          ],
        ],
      ),
    );
  }

  // 9. Backup & Restore
  Widget _buildBackupAndRestoreCard(SupabaseService service) {
    return _formCard(
      title: 'Cloud Integration & Data Backup',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: service.isConnected ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  service.isConnected ? 'Cloud Connected' : 'Local Offline Standby',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: service.isConnected ? const Color(0xFF047857) : const Color(0xFFB45309)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(controller: _supabaseUrlCtrl, decoration: const InputDecoration(labelText: 'Supabase Project REST URL', prefixIcon: Icon(Icons.link))),
          const SizedBox(height: 12),
          TextField(controller: _supabaseKeyCtrl, decoration: const InputDecoration(labelText: 'Supabase Anon / Publishable Key', prefixIcon: Icon(Icons.key))),
          const SizedBox(height: 12),
          TextField(controller: _geminiKeyCtrl, decoration: const InputDecoration(labelText: 'Google Gemini API Key (for AI Menu Image Scanner)', prefixIcon: Icon(Icons.auto_awesome))),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
                onPressed: () => _saveSettings(service),
                icon: const Icon(Icons.sync, size: 16),
                label: const Text('Reconnect Cloud'),
              ),
              OutlinedButton.icon(
                onPressed: () => _exportLocalBackup(service),
                icon: const Icon(Icons.file_download_outlined, size: 16),
                label: const Text('Export JSON Backup'),
              ),
              OutlinedButton.icon(
                onPressed: () => _importLocalBackup(service),
                icon: const Icon(Icons.file_upload_outlined, size: 16),
                label: const Text('Import Backup'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 14),
          const Text(
            'Danger Zone / Reset POS System',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFE11D48)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Wipe all orders, customers, transactions, purchases, expenses, and active carts from local storage and Supabase to start a clean, brand new POS.',
            style: TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => _confirmResetAllData(service),
            icon: const Icon(Icons.delete_forever_outlined, size: 18),
            label: const Text('Reset All POS Data & Clear Supabase', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmResetAllData(SupabaseService service) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Reset All POS Data?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          content: const Text(
            'This will permanently clear all orders, customers, carts, purchases, and expenses both locally and in Supabase Cloud.\n\n'
            'Your menu items and settings will be preserved so you can start a fresh register immediately.\n\n'
            'Are you sure you want to proceed?',
            style: TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE11D48),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await service.resetAllDataForNewPos();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✓ Full POS system reset completed. Started clean new session!'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                  setState(() {});
                }
              },
              child: const Text('Yes, Reset All Data'),
            ),
          ],
        );
      },
    );
  }

  Widget _formCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.ink)),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }

  void _exportLocalBackup(SupabaseService service) async {
    final settings = service.settings;
    final state = jsonEncode({
      'restaurantName': settings.restaurantName,
      'headerSideHeading': settings.headerSideHeading,
      'phone': settings.phone,
      'address': settings.address,
      'email': settings.email,
      'gstin': settings.gstin,
      'fssai': settings.fssai,
      'receiptHeader': settings.receiptHeader,
      'receiptFooter': settings.receiptFooter,
      'receiptWidth': settings.receiptWidth,
      'receiptFontSize': settings.receiptFontSize,
      'currencySymbol': settings.currencySymbol,
      'cgstRate': settings.cgstRate,
      'sgstRate': settings.sgstRate,
      'enableGst': settings.enableGst,
      'defaultDiscount': settings.defaultDiscount,
      'loyaltyOrderThreshold': settings.loyaltyOrderThreshold,
      'enableLoyalty': settings.enableLoyalty,
      'defaultOrderMode': settings.defaultOrderMode,
      'accentColor': settings.accentColor,
      'tableCount': settings.tableCount,
      'billingGridColumns': settings.billingGridColumns,
      'menuGridColumns': settings.menuGridColumns,
      'fontFamily': settings.fontFamily,
      'showOffersBanner': settings.showOffersBanner,
      'bannerAutoSlideSeconds': settings.bannerAutoSlideSeconds,
      'showPhoneOnReceipt': settings.showPhoneOnReceipt,
      'showAddressOnReceipt': settings.showAddressOnReceipt,
      'showTaxOnReceipt': settings.showTaxOnReceipt,
      'showCustomerOnReceipt': settings.showCustomerOnReceipt,
      'autoPrintReceipt': settings.autoPrintReceipt,
      'supabaseUrl': settings.supabaseUrl,
      'supabaseAnonKey': settings.supabaseAnonKey,
      'geminiApiKey': settings.geminiApiKey,
    });
    final bytes = utf8.encode(state);
    final fileName = 'Sri_Tabemashou_Backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json';
    await FilePicker.platform.saveFile(
      dialogTitle: 'Save backup',
      fileName: fileName,
      bytes: bytes,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup exported successfully!')));
    }
  }

  void _importLocalBackup(SupabaseService service) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result != null && result.files.single.bytes != null) {
      final jsonStr = utf8.decode(result.files.single.bytes!);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final current = service.settings;
      String stringValue(String key, String fallback) => data[key] is String ? data[key] as String : fallback;
      int intValue(String key, int fallback) => data[key] is int ? data[key] as int : fallback;
      double doubleValue(String key, double fallback) => data[key] is num ? (data[key] as num).toDouble() : fallback;
      bool boolValue(String key, bool fallback) => data[key] is bool ? data[key] as bool : fallback;

      service.saveSettings(AppSettings(
        restaurantName: stringValue('restaurantName', current.restaurantName),
        headerSideHeading: stringValue('headerSideHeading', current.headerSideHeading),
        phone: stringValue('phone', current.phone),
        address: stringValue('address', current.address),
        email: stringValue('email', current.email),
        gstin: stringValue('gstin', current.gstin),
        fssai: stringValue('fssai', current.fssai),
        receiptHeader: stringValue('receiptHeader', current.receiptHeader),
        receiptFooter: stringValue('receiptFooter', current.receiptFooter),
        receiptWidth: intValue('receiptWidth', current.receiptWidth),
        receiptFontSize: stringValue('receiptFontSize', current.receiptFontSize),
        currencySymbol: stringValue('currencySymbol', current.currencySymbol),
        cgstRate: doubleValue('cgstRate', current.cgstRate),
        sgstRate: doubleValue('sgstRate', current.sgstRate),
        enableGst: boolValue('enableGst', current.enableGst),
        defaultDiscount: doubleValue('defaultDiscount', current.defaultDiscount),
        loyaltyOrderThreshold: intValue('loyaltyOrderThreshold', current.loyaltyOrderThreshold),
        enableLoyalty: boolValue('enableLoyalty', current.enableLoyalty),
        defaultOrderMode: stringValue('defaultOrderMode', current.defaultOrderMode),
        accentColor: stringValue('accentColor', current.accentColor),
        tableCount: intValue('tableCount', current.tableCount),
        billingGridColumns: intValue('billingGridColumns', current.billingGridColumns),
        menuGridColumns: intValue('menuGridColumns', current.menuGridColumns),
        fontFamily: stringValue('fontFamily', current.fontFamily),
        showOffersBanner: boolValue('showOffersBanner', current.showOffersBanner),
        bannerAutoSlideSeconds: intValue('bannerAutoSlideSeconds', current.bannerAutoSlideSeconds),
        showPhoneOnReceipt: boolValue('showPhoneOnReceipt', current.showPhoneOnReceipt),
        showAddressOnReceipt: boolValue('showAddressOnReceipt', current.showAddressOnReceipt),
        showTaxOnReceipt: boolValue('showTaxOnReceipt', current.showTaxOnReceipt),
        showCustomerOnReceipt: boolValue('showCustomerOnReceipt', current.showCustomerOnReceipt),
        autoPrintReceipt: boolValue('autoPrintReceipt', current.autoPrintReceipt),
        supabaseUrl: stringValue('supabaseUrl', current.supabaseUrl),
        supabaseAnonKey: stringValue('supabaseAnonKey', current.supabaseAnonKey),
        geminiApiKey: stringValue('geminiApiKey', current.geminiApiKey),
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup imported successfully!')));
        setState(() {});
      }
    }
  }
}
