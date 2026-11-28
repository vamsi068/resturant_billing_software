import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';
import '../models/inventory_item.dart';
import '../models/customer.dart';
import '../models/staff_member.dart';
import '../models/coupon.dart';
import '../models/purchase.dart';
import '../models/expense.dart';

class CsvExportService {
  static Future<void> exportOrders(List<OrderModel> orders, BuildContext context) async {
    final rows = <List<dynamic>>[
      ['Order ID', 'Date', 'Time', 'Customer', 'Mobile', 'Mode', 'Table', 'Subtotal', 'Discount', 'CGST', 'SGST', 'Total', 'Status']
    ];
    for (var o in orders) {
      rows.add([
        o.id,
        o.date,
        o.time,
        o.customerName,
        o.customerMobile,
        o.mode,
        o.table,
        o.subtotal,
        o.discount,
        o.cgst,
        o.sgst,
        o.total,
        o.status,
      ]);
    }
    await _downloadCsv('orders.csv', rows, context);
  }

  static Future<void> exportInventory(List<InventoryItem> items, BuildContext context) async {
    final rows = <List<dynamic>>[
      ['Product Name', 'Quantity', 'Unit', 'Reorder Level', 'Status']
    ];
    for (var i in items) {
      rows.add([
        i.name,
        i.qty,
        i.unit,
        i.reorderLevel,
        i.isLowStock ? 'Low Stock' : 'In Stock',
      ]);
    }
    await _downloadCsv('inventory.csv', rows, context);
  }

  static Future<void> exportCustomers(List<CustomerModel> customers, BuildContext context) async {
    final rows = <List<dynamic>>[
      ['Customer Name', 'Mobile Number', 'Total Orders', 'Total Spent', 'Last Visit']
    ];
    for (var c in customers) {
      rows.add([
        c.name,
        c.mobile,
        c.ordersCount,
        c.totalSpent,
        c.lastVisit?.toIso8601String() ?? '',
      ]);
    }
    await _downloadCsv('customers.csv', rows, context);
  }

  static Future<void> exportStaff(List<StaffMember> staff, BuildContext context) async {
    final rows = <List<dynamic>>[
      ['Name', 'Mobile', 'Role', 'Status', 'Salary']
    ];
    for (var s in staff) {
      rows.add([
        s.name,
        s.phone,
        s.role,
        s.status,
        s.salary,
      ]);
    }
    await _downloadCsv('staff.csv', rows, context);
  }

  static Future<void> exportCoupons(List<CouponModel> coupons, BuildContext context) async {
    final rows = <List<dynamic>>[
      ['Coupon Code', 'Discount %', 'Min. Bill', 'Expiry Date', 'Status']
    ];
    for (var c in coupons) {
      rows.add([
        c.code,
        c.discount,
        c.minOrder,
        c.expiryDate ?? 'No expiry',
        c.status,
      ]);
    }
    await _downloadCsv('coupons.csv', rows, context);
  }

  static Future<void> exportFinancialReport({
    required List<OrderModel> orders,
    required List<PurchaseItem> purchases,
    required List<ExpenseItem> expenses,
    required BuildContext context,
  }) async {
    final rows = <List<dynamic>>[
      ['Type', 'Date', 'Reference / Title', 'Category / Details', 'Amount (INR)']
    ];
    for (var o in orders) {
      rows.add(['Sale', o.date, o.id, '${o.customerName} (${o.mode})', o.total]);
    }
    for (var p in purchases) {
      rows.add(['Purchase', p.purchaseDate, p.item, '${p.supplier} (${p.qty} ${p.unit})', -p.total]);
    }
    for (var e in expenses) {
      rows.add(['Expense', e.expenseDate, e.title, e.category, -e.amount]);
    }
    await _downloadCsv('financial_report.csv', rows, context);
  }

  static Future<void> _downloadCsv(String filename, List<List<dynamic>> rows, BuildContext context) async {
    try {
      final csvData = const ListToCsvConverter().convert(rows);
      final bytes = utf8.encode(csvData);
      final base64String = base64Encode(bytes);
      final uri = Uri.parse('data:text/csv;charset=utf-8;base64,$base64String');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported $filename successfully!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export CSV: $e')),
        );
      }
    }
  }
}
