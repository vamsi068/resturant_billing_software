import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/coupon.dart';
import '../services/supabase_service.dart';
import '../services/csv_export_service.dart';
import '../widgets/stat_card.dart';
import '../theme/app_theme.dart';

class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key});

  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _minOrderController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  DateTime? _expiryDate;

  @override
  void dispose() {
    _searchController.dispose();
    _codeController.dispose();
    _discountController.dispose();
    _minOrderController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  void _clearForm() {
    _codeController.clear();
    _discountController.clear();
    _minOrderController.clear();
    _mobileController.clear();
    setState(() => _expiryDate = null);
  }

  void _sendWhatsAppReminder(BuildContext context, SupabaseService service, dynamic c) async {
    final mobile = c.targetMobile.replaceAll(RegExp(r'\D'), '');
    final days = c.daysUntilExpiry ?? 0;
    final message = Uri.encodeComponent(
      '🌟 *Exclusive Reminder from ${service.settings.restaurantName}* 🌟\n\n'
      'Hello valued guest! Your exclusive coupon *${c.code}* for *${c.discount.toStringAsFixed(0)}% OFF* '
      'is expiring in *${days > 0 ? '$days days' : 'soon'}*!\n\n'
      '🍽️ Don’t miss out on delicious food! Visit us at ${service.settings.address} or order today.\n'
      '📞 Call: ${service.settings.phone}',
    );

    final url = mobile.length == 10
        ? 'https://wa.me/91$mobile?text=$message'
        : 'https://wa.me/?text=$message';

    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      service.recordCouponNotification(c.code);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('WhatsApp reminder logged for ${c.code} (Notified: ${c.notifyCount} times)')),
        );
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹',
      decimalDigits: 0,
    );

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final query = _searchController.text.trim().toLowerCase();
        final filteredCoupons = service.coupons.where((c) {
          return query.isEmpty ||
              c.code.toLowerCase().contains(query) ||
              (c.targetMobile ?? '').contains(query) ||
              (c.occasion ?? '').toLowerCase().contains(query);
        }).toList();

        final activeCoupons = service.coupons.where((c) => c.status == 'Active').length;
        final maxDiscount = service.coupons.isEmpty
            ? 0.0
            : service.coupons.map((c) => c.discount).reduce((a, b) => a > b ? a : b);

        final expiringList = service.expiringCouponsWithin7Days;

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
                      const Text('Coupons & Festival Offers', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                      ElevatedButton.icon(
                        onPressed: () => CsvExportService.exportCoupons(filteredCoupons, context),
                        icon: const Icon(Icons.file_download_outlined, size: 18),
                        label: const Text('Export CSV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text('Generate welcome 10% coupons, festival campaigns, monitor 7-day expirations and notify customers.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                ],
              ),

              const SizedBox(height: 20),

              // KPI Stats
              ResponsiveStatGrid(
                cards: [
                  StatCard(title: 'Total Coupons', value: '${service.coupons.length}'),
                  StatCard(title: 'Active Coupons', value: '$activeCoupons'),
                  StatCard(title: 'Highest Discount', value: '${maxDiscount.toStringAsFixed(0)}%'),
                  StatCard(title: 'Expiring in 7 Days', value: '${expiringList.length}'),
                ],
              ),

              const SizedBox(height: 20),

              // 7-Day Expiring Coupons Alert Section
              if (expiringList.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.alarm, color: Color(0xFFDC2626), size: 22),
                          const SizedBox(width: 8),
                          Text(
                            '⚠️ Coupons Expiring within 7 Days (${expiringList.length} Action Needed)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF991B1B)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Remind your customers before their 30-day coupon expires so they don’t miss out. Keep track of how many times each customer was notified.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF7F1D1D)),
                      ),
                      const SizedBox(height: 12),
                      ...expiringList.map((c) {
                        final daysLeft = c.daysUntilExpiry;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDC2626),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      c.code,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${c.discount.toStringAsFixed(0)}% OFF ${c.occasion?.isNotEmpty == true ? '· ${c.occasion}' : ''} ${c.targetMobile?.isNotEmpty == true ? '· Customer: ${c.targetMobile}' : ''}',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                      ),
                                      Text(
                                        'Expires on: ${c.expiryDate} (${daysLeft > 0 ? '$daysLeft days left' : 'Today!'}) · Reminders sent: ${c.notifyCount} times',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.whatsappGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                onPressed: () => _sendWhatsAppReminder(context, service, c),
                                icon: const Icon(Icons.send_rounded, size: 14),
                                label: Text(c.notifyCount > 0 ? 'Remind Again (${c.notifyCount})' : 'Remind on WhatsApp', style: const TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Quick Festival & Occasion 1-Click Generator
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.celebration, color: Color(0xFFD97706), size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Generate Festival & Occasion Campaigns (1-Click)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF92400E)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap any occasion below to automatically generate active coupon codes with 30-day validity.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF78350F)),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _festivalChip(
                          icon: '🪔',
                          title: 'Diwali Dhamaka 20%',
                          onTap: () {
                            service.generateFestivalCoupon(festivalName: 'Diwali Dhamaka', discount: 20.0, minOrder: 0.0, validDays: 30);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diwali 20% coupon generated!')));
                          },
                        ),
                        _festivalChip(
                          icon: '🎉',
                          title: 'New Year Fiesta 25%',
                          onTap: () {
                            service.generateFestivalCoupon(festivalName: 'New Year Fiesta', discount: 25.0, minOrder: 0.0, validDays: 30);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New Year 25% coupon generated!')));
                          },
                        ),
                        _festivalChip(
                          icon: '🌙',
                          title: 'Eid Mubarak 20%',
                          onTap: () {
                            service.generateFestivalCoupon(festivalName: 'Eid Mubarak', discount: 20.0, minOrder: 0.0, validDays: 30);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Eid Mubarak 20% coupon generated!')));
                          },
                        ),
                        _festivalChip(
                          icon: '🎄',
                          title: 'Christmas Feast 20%',
                          onTap: () {
                            service.generateFestivalCoupon(festivalName: 'Christmas Feast', discount: 20.0, minOrder: 0.0, validDays: 30);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Christmas 20% coupon generated!')));
                          },
                        ),
                        _festivalChip(
                          icon: '🔥',
                          title: 'Weekend Special 15%',
                          onTap: () {
                            service.generateFestivalCoupon(festivalName: 'Weekend Special', discount: 15.0, minOrder: 0.0, validDays: 30);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Weekend 15% coupon generated!')));
                          },
                        ),
                        _festivalChip(
                          icon: '🎁',
                          title: 'Happy Hours 10%',
                          onTap: () {
                            service.generateFestivalCoupon(festivalName: 'Happy Hours', discount: 10.0, minOrder: 0.0, validDays: 30);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Happy Hours 10% coupon generated!')));
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Create Custom Coupon Code Form Card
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
                    const Text('Create Custom Coupon Code', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.ink)),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 220,
                          child: TextField(
                            controller: _codeController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(labelText: 'Coupon Code (e.g. WELCOME10)'),
                          ),
                        ),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _discountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Discount %'),
                          ),
                        ),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: _minOrderController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Min. Bill (₹)'),
                          ),
                        ),
                        SizedBox(
                          width: 160,
                          child: TextField(
                            controller: _mobileController,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            decoration: const InputDecoration(
                              counterText: '',
                              labelText: 'Target Mobile (Optional)',
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now().add(const Duration(days: 30)),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) setState(() => _expiryDate = picked);
                          },
                          icon: const Icon(Icons.event, size: 16),
                          label: Text(_expiryDate == null ? 'Expiry Date' : DateFormat('dd/MM/yy').format(_expiryDate!)),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.orange,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          ),
                          onPressed: () {
                            final code = _codeController.text.trim().toUpperCase();
                            final disc = double.tryParse(_discountController.text) ?? 10.0;
                            final minOrder = double.tryParse(_minOrderController.text) ?? 0.0;
                            final targetMobile = _mobileController.text.trim();

                            if (code.isNotEmpty) {
                              final coupon = CouponModel(
                                code: code,
                                discount: disc,
                                minOrder: minOrder,
                                expiryDate: _expiryDate != null ? DateFormat('yyyy-MM-dd').format(_expiryDate!) : null,
                                status: 'Active',
                                targetMobile: targetMobile,
                                occasion: 'Custom',
                              );
                              service.addCoupon(coupon);
                              _clearForm();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Coupon $code created!')),
                              );
                            }
                          },
                          child: const Text('Create Coupon'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Coupon Register Table (Clean intrinsic layout with horizontal scrolling)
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
                          const Text('Coupon Register', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(
                            width: 280,
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Search coupon or mobile...',
                                prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.muted),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    filteredCoupons.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(40),
                            alignment: Alignment.center,
                            child: const Text('No coupons created yet.', style: TextStyle(color: AppTheme.muted)),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final double minTableWidth = 880;
                                final double effectiveWidth = math.max(constraints.maxWidth, minTableWidth);
                                return SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(minWidth: effectiveWidth),
                                    child: DataTable(
                                      columnSpacing: 16,
                                      horizontalMargin: 16,
                                      dataRowMinHeight: 52,
                                      dataRowMaxHeight: 56,
                                      headingRowColor: WidgetStateProperty.all(const Color(0xFFF7F8FA)),
                                      columns: const [
                                        DataColumn(label: SizedBox(width: 120, child: Text('Coupon Code', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 80, child: Text('Discount', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 130, child: Text('Target / Type', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 90, child: Text('Min. Order', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 110, child: Text('Expiry Date', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 90, child: Text('Reminders', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 90, child: Text('Status', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                        DataColumn(label: SizedBox(width: 130, child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold), softWrap: false))),
                                      ],
                                      rows: filteredCoupons.map((c) {
                                        final isActive = c.status == 'Active';

                                        return DataRow(
                                          cells: [
                                            DataCell(
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  c.code,
                                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orange),
                                                  softWrap: false,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 80,
                                                child: Text(
                                                  '${c.discount.toStringAsFixed(0)}%',
                                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 130,
                                                child: Text(
                                                  (c.targetMobile?.isNotEmpty ?? false)
                                                      ? '📱 ${c.targetMobile}'
                                                      : ((c.occasion?.isNotEmpty ?? false) ? '🎉 ${c.occasion}' : 'All Customers'),
                                                  style: const TextStyle(fontSize: 12),
                                                  softWrap: false,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 90,
                                                child: Text(
                                                  c.minOrder > 0 ? currencyFormat.format(c.minOrder) : 'No min.',
                                                  style: const TextStyle(fontSize: 12),
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 110,
                                                child: Text(
                                                  c.expiryDate != null ? c.expiryDate! : 'No expiry',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: (c.isExpiringWithin(7) && !c.isUsed) ? Colors.red : AppTheme.ink,
                                                    fontWeight: (c.isExpiringWithin(7) && !c.isUsed) ? FontWeight.bold : FontWeight.normal,
                                                  ),
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 90,
                                                child: Text(
                                                  '${c.notifyCount} sent',
                                                  style: const TextStyle(fontSize: 12),
                                                  softWrap: false,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 90,
                                                child: Align(
                                                  alignment: Alignment.centerLeft,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: c.isUsed
                                                          ? Colors.grey.shade200
                                                          : (isActive ? AppTheme.successBg : AppTheme.dangerBg),
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                    child: Text(
                                                      c.isUsed ? 'Redeemed' : c.status,
                                                      style: TextStyle(
                                                        color: c.isUsed ? Colors.grey : (isActive ? AppTheme.success : AppTheme.danger),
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
                                                width: 130,
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    if (c.targetMobile?.isNotEmpty == true && !c.isUsed) ...[
                                                      IconButton(
                                                        icon: const Icon(Icons.send_rounded, color: AppTheme.whatsappGreen, size: 18),
                                                        tooltip: 'Remind on WhatsApp',
                                                        padding: EdgeInsets.zero,
                                                        constraints: const BoxConstraints(minWidth: 28),
                                                        onPressed: () => _sendWhatsAppReminder(context, service, c),
                                                      ),
                                                    ],
                                                    TextButton(
                                                      style: TextButton.styleFrom(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                                        minimumSize: Size.zero,
                                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                      ),
                                                      onPressed: c.id == null
                                                          ? null
                                                          : () => service.toggleCouponStatus(c.id!),
                                                      child: Text(
                                                        isActive ? 'Disable' : 'Enable',
                                                        style: TextStyle(
                                                          color: isActive ? Colors.orange : AppTheme.success,
                                                          fontSize: 11,
                                                        ),
                                                        softWrap: false,
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                                      tooltip: 'Delete Coupon',
                                                      padding: EdgeInsets.zero,
                                                      constraints: const BoxConstraints(minWidth: 28),
                                                      onPressed: c.id == null
                                                          ? null
                                                          : () => service.deleteCoupon(c.id!),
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

              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _festivalChip({
    required String icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF59E0B)),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 1))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF92400E))),
          ],
        ),
      ),
    );
  }
}
