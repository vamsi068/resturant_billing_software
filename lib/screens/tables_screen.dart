import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../widgets/stat_card.dart';
import '../theme/app_theme.dart';

class TablesScreen extends StatefulWidget {
  final Function(int) onNavigate;

  const TablesScreen({super.key, required this.onNavigate});

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final query = _searchController.text.trim().toLowerCase();
        final filteredTables = service.tables.where((t) {
          return query.isEmpty || t.name.toLowerCase().contains(query) || t.status.toLowerCase().contains(query);
        }).toList();

        final availableCount = service.tables.where((t) => t.status == 'Available').length;
        final occupiedCount = service.tables.where((t) => t.status == 'Occupied').length;
        final reservedCount = service.tables.where((t) => t.status == 'Reserved').length;

        return LayoutBuilder(
          builder: (context, constraints) {
            int columns = 4;
            double ratio = 1.15;
            if (constraints.maxWidth < 600) {
              columns = 1;
              ratio = 1.85;
            } else if (constraints.maxWidth < 900) {
              columns = 2;
              ratio = 1.32;
            } else if (constraints.maxWidth < 1250) {
              columns = 3;
              ratio = 1.2;
            }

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
                          const Text('Table Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                          ElevatedButton.icon(
                            onPressed: () => _showAddTableDialog(context, service),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Table'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text('Monitor seating, mark tables occupied or available, and select for billing.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // KPI Stats
                  ResponsiveStatGrid(
                    cards: [
                      StatCard(title: 'Total Tables', value: '${service.tables.length}'),
                      StatCard(title: 'Available', value: '$availableCount'),
                      StatCard(title: 'Occupied', value: '$occupiedCount', isWarning: occupiedCount > 0),
                      StatCard(title: 'Reserved', value: '$reservedCount'),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Search Bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Search table name or status...',
                        prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.muted),
                        isDense: true,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Tables Grid
                  if (filteredTables.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Text('No tables match your search.', style: TextStyle(color: AppTheme.muted)),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        childAspectRatio: ratio,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: filteredTables.length,
                      itemBuilder: (context, index) {
                    final table = filteredTables[index];
                    final realIndex = service.tables.indexOf(table);
                    final isOccupied = table.status == 'Occupied';
                    final isReserved = table.status == 'Reserved';

                    Color statusBg = AppTheme.successBg;
                    Color statusColor = AppTheme.success;
                    if (isOccupied) {
                      statusBg = AppTheme.dangerBg;
                      statusColor = AppTheme.danger;
                    } else if (isReserved) {
                      statusBg = AppTheme.warningBg;
                      statusColor = AppTheme.warning;
                    }

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isOccupied
                              ? const Color(0xFFFECACA)
                              : isReserved
                                  ? const Color(0xFFFDE68A)
                                  : AppTheme.line,
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 1)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Icon(Icons.table_restaurant, color: AppTheme.orange, size: 26),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: statusBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  table.status,
                                  style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            table.name,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ink),
                          ),
                          Text(
                            '${table.seats} seats${table.notes.isNotEmpty ? ' · ${table.notes}' : ''}',
                            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              // Select for bill button
                              Expanded(
                                flex: 3,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: () {
                                    service.setSelectedTable(table.name);
                                    service.setOrderMode('Dine In');
                                    widget.onNavigate(1); // Navigate to billing screen
                                  },
                                  child: const Text('Select Table'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Status change dropdown
                              Expanded(
                                flex: 3,
                                child: Container(
                                  height: 34,
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.bg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.line),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: table.status,
                                      isExpanded: true,
                                      style: const TextStyle(fontSize: 11, color: AppTheme.ink, fontWeight: FontWeight.w600),
                                      items: ['Available', 'Occupied', 'Reserved']
                                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          service.updateTableStatus(realIndex, v);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                tooltip: 'Remove Table',
                                onPressed: () {
                                  service.deleteTable(realIndex);
                                },
                              ),
                            ],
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

  void _showAddTableDialog(BuildContext context, SupabaseService service) {
    final nextNumber = service.tables.length + 1;
    final nameCtrl = TextEditingController(text: 'T$nextNumber');
    final seatsCtrl = TextEditingController(text: '4');

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Add Restaurant Table', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Table Name (e.g. T9)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: seatsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Number of Seats'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final seats = int.tryParse(seatsCtrl.text) ?? 4;
                if (name.isNotEmpty) {
                  service.addTable(name, seats: seats);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add Table'),
            ),
          ],
        );
      },
    );
  }
}
