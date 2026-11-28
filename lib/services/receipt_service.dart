import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';
import '../models/cart_item.dart';
import '../models/app_settings.dart';

class ReceiptService {
  static Future<void> printReceipt(OrderModel order, AppSettings settings) async {
    final pdf = pw.Document();

    // 80mm = 3-inch thermal POS (~226pt), 58mm = 2-inch compact thermal POS (~164pt), 0 = Auto-scale PDF
    final PdfPageFormat pageFormat;
    if (settings.receiptWidth == 58) {
      pageFormat = const PdfPageFormat(58 * PdfPageFormat.mm, double.infinity, marginAll: 3 * PdfPageFormat.mm);
    } else if (settings.receiptWidth == 0) {
      pageFormat = PdfPageFormat.a4.copyWith(
        marginTop: 15 * PdfPageFormat.mm,
        marginBottom: 15 * PdfPageFormat.mm,
        marginLeft: 15 * PdfPageFormat.mm,
        marginRight: 15 * PdfPageFormat.mm,
      );
    } else {
      pageFormat = const PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 4 * PdfPageFormat.mm);
    }

    final double fontDelta = settings.receiptFontSize == 'compact'
        ? -1.2
        : (settings.receiptFontSize == 'large' ? 1.5 : 0.0);

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context context) {
          final items = order.items;
          final totalQty = order.totalQty;
          final roundOff = (order.total - (order.subtotal - order.discount + order.cgst + order.sgst));

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              if (settings.receiptHeader.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    settings.receiptHeader,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10 + fontDelta),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              pw.Center(
                child: pw.Text(
                  settings.restaurantName.toUpperCase(),
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13 + fontDelta),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              if (settings.showAddressOnReceipt && settings.address.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    settings.address,
                    style: const pw.TextStyle(fontSize: 8),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              if (settings.showPhoneOnReceipt && settings.phone.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    'PH: ${settings.phone}',
                    style: const pw.TextStyle(fontSize: 8),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              if (settings.email.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    settings.email,
                    style: const pw.TextStyle(fontSize: 8),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              if (settings.showTaxOnReceipt && settings.gstin.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    'GSTIN: ${settings.gstin}',
                    style: const pw.TextStyle(fontSize: 8),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              if (settings.showTaxOnReceipt && settings.fssai.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    'FSSAI: ${settings.fssai}',
                    style: const pw.TextStyle(fontSize: 8),
                    textAlign: pw.TextAlign.center,
                  ),
                ),

              pw.SizedBox(height: 3),
              _dashedLine(),
              pw.SizedBox(height: 3),

              // Metadata
              if (settings.showCustomerOnReceipt && order.customerName.isNotEmpty)
                pw.Text('Name: ${order.customerName}', style: const pw.TextStyle(fontSize: 8)),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Date: ${order.date}', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(
                    '${order.mode}${order.mode == 'Dine In' && order.table != '—' ? ' : ${order.table}' : ''}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                  ),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(order.time, style: const pw.TextStyle(fontSize: 8)),
                  pw.Text('Bill No.: ${order.id}', style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              if (settings.showCustomerOnReceipt && order.customerMobile.isNotEmpty)
                pw.Text('Mobile: ${order.customerMobile}', style: const pw.TextStyle(fontSize: 8)),

              pw.SizedBox(height: 3),
              _dashedLine(),
              pw.SizedBox(height: 3),

              // Item headers
              pw.Row(
                children: [
                  pw.Expanded(flex: 4, child: pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8))),
                  pw.Expanded(flex: 1, child: pw.Text('Qty', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8))),
                  pw.Expanded(flex: 2, child: pw.Text('Price', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8))),
                  pw.Expanded(flex: 2, child: pw.Text('Amount', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8))),
                ],
              ),
              pw.SizedBox(height: 2),
              _dashedLine(),
              pw.SizedBox(height: 2),

              // Item rows
              ...items.map((i) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(
                          '${i.product.name}${i.isLoyaltyFree ? ' (FREE REWARD)' : ''}',
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      ),
                      pw.Expanded(
                        flex: 1,
                        child: pw.Text('${i.qty}', textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 7.5)),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          i.isLoyaltyFree ? '0.00' : i.unitPrice.toStringAsFixed(2),
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          i.isLoyaltyFree ? 'FREE' : i.totalPrice.toStringAsFixed(2),
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              pw.SizedBox(height: 3),
              _dashedLine(),
              pw.SizedBox(height: 3),

              // Totals
              _receiptRow('Total Qty: $totalQty', 'Sub Total', order.subtotal.toStringAsFixed(2)),
              if (order.discount > 0)
                _receiptRow('', 'Discount', '-${order.discount.toStringAsFixed(2)}'),
              if (settings.showTaxOnReceipt && settings.enableGst) ...[
                _receiptRow('', 'CGST @${settings.cgstRate}%', order.cgst.toStringAsFixed(2)),
                _receiptRow('', 'SGST @${settings.sgstRate}%', order.sgst.toStringAsFixed(2)),
              ],
              _receiptRow('', 'Round off', '${roundOff >= 0 ? '+' : ''}${roundOff.toStringAsFixed(2)}'),

              pw.SizedBox(height: 3),
              pw.Container(
                decoration: const pw.BoxDecoration(
                  border: pw.Border.symmetric(
                    horizontal: pw.BorderSide(color: PdfColors.black, width: 1),
                  ),
                ),
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Grand Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                    pw.Text('${settings.currencySymbol}${order.total.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),

              pw.SizedBox(height: 5),
              _dashedLine(),
              pw.SizedBox(height: 4),

              // Footer
              pw.Center(
                child: pw.Text(
                  settings.receiptFooter,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Computer generated bill',
                  style: const pw.TextStyle(fontSize: 7),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Receipt_${order.id}',
    );
  }

  static Future<void> printKot(String mode, String table, List<CartItem> items, String customerName) async {
    final pdf = pw.Document();
    final pageFormat = PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 4 * PdfPageFormat.mm);

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context context) {
          final now = DateTime.now();
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  'KITCHEN ORDER TICKET (KOT)',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  '$mode ${mode == 'Dine In' ? '· $table' : ''}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  '${now.day}/${now.month}/${now.year} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 4),
              _dashedLine(),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  pw.Text('Qty', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                ],
              ),
              pw.SizedBox(height: 2),
              _dashedLine(),
              pw.SizedBox(height: 2),
              ...items.map((i) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 2),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            i.product.name,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
                          ),
                        ),
                        pw.Text('${i.qty}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                      ],
                    ),
                  )),
              pw.SizedBox(height: 4),
              _dashedLine(),
              pw.SizedBox(height: 3),
              pw.Text('Customer: ${customerName.isNotEmpty ? customerName : 'Walk-in'}', style: const pw.TextStyle(fontSize: 8)),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'KOT_${table}_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  static pw.Widget _dashedLine() {
    return pw.Container(
      height: 1,
      child: pw.LayoutBuilder(
        builder: (context, constraints) {
          final boxWidth = constraints?.maxWidth ?? 200;
          const dashWidth = 3.0;
          const dashSpace = 2.0;
          final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
          return pw.Flex(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            direction: pw.Axis.horizontal,
            children: List.generate(dashCount, (_) {
              return pw.SizedBox(
                width: dashWidth,
                height: 1,
                child: pw.DecoratedBox(decoration: const pw.BoxDecoration(color: PdfColors.black)),
              );
            }),
          );
        },
      ),
    );
  }

  static pw.Widget _receiptRow(String col1, String col2, String col3) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(col1, style: const pw.TextStyle(fontSize: 7.5)),
          pw.Row(
            children: [
              pw.Text(col2, style: const pw.TextStyle(fontSize: 7.5)),
              pw.SizedBox(width: 8),
              pw.Text(col3, style: const pw.TextStyle(fontSize: 7.5)),
            ],
          ),
        ],
      ),
    );
  }

  // Send WhatsApp bill
  static Future<void> shareWhatsAppBill(OrderModel order, AppSettings settings, BuildContext context) async {
    final raw = order.customerMobile;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    String phone = digits;
    if (digits.length == 10) {
      phone = '91$digits';
    } else if (digits.length == 12 && digits.startsWith('91')) {
      phone = digits;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid 10-digit Indian mobile number.')),
      );
      return;
    }

    final itemLines = order.items
        .asMap()
        .entries
        .map((e) => '${e.key + 1}. ${e.value.product.name} × ${e.value.qty} — ₹${e.value.totalPrice.toStringAsFixed(2)}')
        .join('\n');

    final message = '''
*${settings.restaurantName} — BILL RECEIPT*
Bill No: ${order.id}
Date: ${order.date} ${order.time}
Customer: ${order.customerName}
Order type: ${order.mode}${order.table != '—' ? ' (${order.table})' : ''}

*Items*
$itemLines

Subtotal: ${settings.currencySymbol}${order.subtotal.toStringAsFixed(2)}
Discount: -${settings.currencySymbol}${order.discount.toStringAsFixed(2)}
${settings.enableGst ? 'CGST: ${settings.currencySymbol}${order.cgst.toStringAsFixed(2)}\nSGST: ${settings.currencySymbol}${order.sgst.toStringAsFixed(2)}\n' : ''}*TOTAL: ${settings.currencySymbol}${order.total.toStringAsFixed(2)}*

Thank you for visiting ${settings.restaurantName}! 🙏
Restaurant Phone: ${settings.phone}
''';

    final uri = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp.')),
        );
      }
    }
  }
}
