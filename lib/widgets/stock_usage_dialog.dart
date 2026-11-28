import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/inventory_item.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import 'stock_image.dart';

class _StockTimelinePoint {
  final DateTime timestamp;
  final String label;
  final String subtitle;
  final double deltaQty;
  final double balanceAfter;
  final bool isPurchase;

  const _StockTimelinePoint({
    required this.timestamp,
    required this.label,
    required this.subtitle,
    required this.deltaQty,
    required this.balanceAfter,
    required this.isPurchase,
  });
}

String resolveStockImageUrl(SupabaseService service, InventoryItem item) {
  if (item.image.trim().isNotEmpty) return item.image.trim();
  final key = item.name.trim().toLowerCase();
  for (final purchase in service.purchases) {
    if (purchase.item.trim().toLowerCase() == key && purchase.image.trim().isNotEmpty) {
      return purchase.image.trim();
    }
  }
  return '';
}

String _formatQty(double value) {
  if ((value - value.roundToDouble()).abs() < 0.001) {
    return value.round().toString();
  }
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

void showInventoryUsageDialog(
  BuildContext context,
  SupabaseService service,
  InventoryItem item,
) {
  final itemKey = item.name.trim().toLowerCase();
  final matchingPurchases = service.purchases
      .where((p) => p.item.trim().toLowerCase() == itemKey)
      .toList();
  final matchingUsages = service.inventoryUsageLogs
      .where((u) => u.itemName.trim().toLowerCase() == itemKey)
      .toList();

  final double purchasedFromRows = matchingPurchases.fold(0.0, (sum, p) => sum + p.qty);
  final double loggedUsed = matchingUsages.fold(0.0, (sum, u) => sum + u.usedQty);
  final double balanceQty = item.qty;

  final double totalPurchased = purchasedFromRows > 0
      ? purchasedFromRows
      : double.parse((balanceQty + loggedUsed).toStringAsFixed(3));
  final double totalUsed = purchasedFromRows > 0
      ? math.max(loggedUsed, math.max(0.0, totalPurchased - balanceQty))
      : loggedUsed;

  final events = <_StockTimelinePoint>[];
  for (final p in matchingPurchases) {
    final parsedDate = DateTime.tryParse(p.purchaseDate) ?? DateTime.now();
    events.add(
      _StockTimelinePoint(
        timestamp: parsedDate,
        label: 'Purchased',
        subtitle: p.supplier.isNotEmpty ? p.supplier : p.purchaseDate,
        deltaQty: p.qty,
        balanceAfter: 0,
        isPurchase: true,
      ),
    );
  }
  for (final u in matchingUsages) {
    events.add(
      _StockTimelinePoint(
        timestamp: u.usedAt,
        label: 'Used',
        subtitle: DateFormat('yyyy-MM-dd HH:mm').format(u.usedAt),
        deltaQty: -u.usedQty,
        balanceAfter: u.balanceQty,
        isPurchase: false,
      ),
    );
  }

  // Sort oldest -> newest so cumulative balance flows accurately over time.
  events.sort((a, b) => a.timestamp.compareTo(b.timestamp));

  // If purchases exceed logged usage + current balance (e.g. usage happened before log tracking),
  // add an inferred prior usage step so the curve ends cleanly at item.qty.
  final double untrackedUsed = purchasedFromRows > 0
      ? math.max(0.0, (purchasedFromRows - loggedUsed) - balanceQty)
      : 0.0;
  if (untrackedUsed > 0.001) {
    events.add(
      _StockTimelinePoint(
        timestamp: DateTime.now().subtract(const Duration(seconds: 1)),
        label: 'Used (Recorded)',
        subtitle: 'Prior stock deduction',
        deltaQty: -untrackedUsed,
        balanceAfter: balanceQty,
        isPurchase: false,
      ),
    );
  } else if (events.isEmpty) {
    events.add(
      _StockTimelinePoint(
        timestamp: DateTime.now(),
        label: 'Opening Stock',
        subtitle: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        deltaQty: balanceQty,
        balanceAfter: balanceQty,
        isPurchase: true,
      ),
    );
  }

  // Recompute running balance across chronological points for smooth graph rendering.
  double running = 0.0;
  final timeline = <_StockTimelinePoint>[];
  for (final ev in events) {
    running = math.max(0.0, double.parse((running + ev.deltaQty).toStringAsFixed(3)));
    timeline.add(
      _StockTimelinePoint(
        timestamp: ev.timestamp,
        label: ev.label,
        subtitle: ev.subtitle,
        deltaQty: ev.deltaQty,
        balanceAfter: running,
        isPurchase: ev.isPurchase,
      ),
    );
  }

  final imageUrl = resolveStockImageUrl(service, item);

  showDialog(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
        title: Row(
          children: [
            StockImage(imageUrl: imageUrl, itemName: item.name, size: 48, borderRadius: 10),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Usage & Balance History (${item.unit})',
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: SizedBox(
          width: 660,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _MetricBox(
                      label: 'Total Purchased',
                      value: '${_formatQty(totalPurchased)} ${item.unit}',
                      color: const Color(0xFF2563EB),
                      bgColor: const Color(0xFFEFF6FF),
                    ),
                    const SizedBox(width: 10),
                    _MetricBox(
                      label: 'Total Used',
                      value: '${_formatQty(totalUsed)} ${item.unit}',
                      color: AppTheme.danger,
                      bgColor: AppTheme.dangerBg,
                    ),
                    const SizedBox(width: 10),
                    _MetricBox(
                      label: 'Balance Qty',
                      value: '${_formatQty(balanceQty)} ${item.unit}',
                      color: AppTheme.success,
                      bgColor: AppTheme.successBg,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Use & Balance Graph',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.ink),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _LegendDot(color: Color(0xFF2563EB), label: 'Purchased'),
                              SizedBox(width: 10),
                              _LegendDot(color: AppTheme.danger, label: 'Used'),
                              SizedBox(width: 10),
                              _LegendDot(color: AppTheme.success, label: 'Balance'),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 190,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _StockUsageBalancePainter(
                            totalPurchased: totalPurchased,
                            totalUsed: totalUsed,
                            balanceQty: balanceQty,
                            unit: item.unit,
                            timeline: timeline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Item Activity Ledger',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.ink),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    children: timeline.reversed.map((entry) {
                      final isPurchase = entry.isPurchase;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppTheme.line, width: 0.6)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isPurchase ? const Color(0xFFEFF6FF) : AppTheme.dangerBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                entry.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isPurchase ? const Color(0xFF2563EB) : AppTheme.danger,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${isPurchase ? '+' : '-'}${_formatQty(entry.deltaQty.abs())} ${item.unit}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    entry.subtitle,
                                    style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Bal: ${_formatQty(entry.balanceAfter)} ${item.unit}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: AppTheme.success,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
      ],
    );
  }
}

class _StockUsageBalancePainter extends CustomPainter {
  final double totalPurchased;
  final double totalUsed;
  final double balanceQty;
  final String unit;
  final List<_StockTimelinePoint> timeline;

  _StockUsageBalancePainter({
    required this.totalPurchased,
    required this.totalUsed,
    required this.balanceQty,
    required this.unit,
    required this.timeline,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = math.max(
      1.0,
      math.max(
        math.max(totalPurchased, totalUsed),
        math.max(balanceQty, timeline.fold(0.0, (m, e) => math.max(m, e.balanceAfter))),
      ),
    );

    const leftPad = 44.0;
    const rightPad = 16.0;
    const topPad = 18.0;
    const bottomPad = 28.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;
    if (chartWidth <= 0 || chartHeight <= 0) return;

    final gridPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;

    // Horizontal grid lines & Y-axis labels
    for (int i = 0; i <= 3; i++) {
      final ratio = i / 3.0;
      final y = topPad + chartHeight * (1 - ratio);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
      final labelVal = maxVal * ratio;
      _drawText(
        canvas,
        _formatQty(labelVal),
        Offset(4, y - 7),
        const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
      );
    }

    // Left 38%: Summary Comparison Bars (Purchased / Used / Balance)
    final barAreaWidth = chartWidth * 0.42;
    final barSpecs = [
      (label: 'Purchased', val: totalPurchased, color: const Color(0xFF2563EB)),
      (label: 'Used', val: totalUsed, color: AppTheme.danger),
      (label: 'Balance', val: balanceQty, color: AppTheme.success),
    ];
    final slotW = barAreaWidth / barSpecs.length;
    final barW = math.min(28.0, slotW * 0.56);

    for (int i = 0; i < barSpecs.length; i++) {
      final spec = barSpecs[i];
      final h = (spec.val / maxVal) * chartHeight;
      final cx = leftPad + slotW * (i + 0.5);
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - barW / 2, topPad + chartHeight - h, barW, math.max(h, 2)),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      canvas.drawRRect(rect, Paint()..color = spec.color);
      _drawText(
        canvas,
        _formatQty(spec.val),
        Offset(cx - 14, topPad + chartHeight - h - 15),
        TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: spec.color),
      );
      _drawText(
        canvas,
        spec.label,
        Offset(cx - 22, topPad + chartHeight + 6),
        const TextStyle(fontSize: 10, color: Color(0xFF4B5563)),
      );
    }

    // Right 55%: Balance Progression Line Chart across events
    final lineStartX = leftPad + barAreaWidth + 24;
    final lineWidth = (size.width - rightPad) - lineStartX;
    if (lineWidth > 40 && timeline.isNotEmpty) {
      final path = Path();
      final fillPath = Path();
      final points = <Offset>[];
      final count = timeline.length;

      for (int i = 0; i < count; i++) {
        final x = count == 1
            ? lineStartX + lineWidth * 0.5
            : lineStartX + (lineWidth * (i / (count - 1)));
        final y = topPad + chartHeight * (1 - (timeline[i].balanceAfter / maxVal));
        final pt = Offset(x, y);
        points.add(pt);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
          fillPath.moveTo(pt.dx, topPad + chartHeight);
          fillPath.lineTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
          fillPath.lineTo(pt.dx, pt.dy);
        }
      }

      if (points.length >= 2) {
        fillPath.lineTo(points.last.dx, topPad + chartHeight);
        fillPath.close();
        canvas.drawPath(
          fillPath,
          Paint()
            ..color = AppTheme.success.withValues(alpha: 0.14)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = AppTheme.success
            ..strokeWidth = 2.4
            ..style = PaintingStyle.stroke,
        );
      }

      for (int i = 0; i < points.length; i++) {
        final pt = points[i];
        final dotColor = timeline[i].isPurchase ? const Color(0xFF2563EB) : AppTheme.danger;
        canvas.drawCircle(pt, 4.5, Paint()..color = Colors.white);
        canvas.drawCircle(pt, 3.3, Paint()..color = dotColor);
        if (i == 0 || i == points.length - 1 || points.length <= 5) {
          _drawText(
            canvas,
            '${_formatQty(timeline[i].balanceAfter)}$unit',
            Offset(pt.dx - 14, pt.dy - 16),
            const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
          );
        }
      }

      _drawText(
        canvas,
        'Balance Trend',
        Offset(lineStartX + lineWidth * 0.5 - 32, topPad + chartHeight + 6),
        const TextStyle(fontSize: 10, color: Color(0xFF4B5563)),
      );
    }
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _StockUsageBalancePainter oldDelegate) =>
      oldDelegate.totalPurchased != totalPurchased ||
      oldDelegate.totalUsed != totalUsed ||
      oldDelegate.balanceQty != balanceQty ||
      oldDelegate.timeline.length != timeline.length;
}
