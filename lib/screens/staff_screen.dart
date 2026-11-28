import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/staff_member.dart';
import '../models/staff_records.dart';
import '../services/supabase_service.dart';
import '../services/csv_export_service.dart';
import '../widgets/staff_profile_view.dart';
import '../theme/app_theme.dart';

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  String _activeTab = 'Staff List'; // 'Staff List', 'Attendance', or 'Shift Schedule / OT'
  final TextEditingController _searchController = TextEditingController();
  StaffMember? _selectedStaff;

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
        final staffList = service.staff;
        if (_selectedStaff != null) {
          final currentIdx = staffList.indexWhere(
            (s) =>
                (_selectedStaff!.id != null && s.id == _selectedStaff!.id) ||
                s.name.trim().toLowerCase() == _selectedStaff!.name.trim().toLowerCase(),
          );
          if (currentIdx >= 0) {
            final currentMember = staffList[currentIdx];
            return StaffProfileView(
              staff: currentMember,
              onBack: () => setState(() => _selectedStaff = null),
              onEditStaff: () => _showEditStaffDialog(context, service, currentMember),
              onDeleteStaff: service.isAdmin && !currentMember.isAdmin
                  ? () async {
                      setState(() => _selectedStaff = null);
                      await service.deleteStaff(currentIdx);
                    }
                  : null,
            );
          }
        }
        final totalStaff = staffList.length;
        final presentCount = staffList.where((s) => s.status.toLowerCase() != 'on leave' && s.status.toLowerCase() != 'inactive').length;
        final onLeaveCount = totalStaff - presentCount;
        final attendancePercent = totalStaff > 0 ? ((presentCount / totalStaff) * 100).round() : 100;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Staff Management',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Admin creates staff profiles, shares email & password, and assigns screen access',
                        style: TextStyle(fontSize: 13, color: AppTheme.muted),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => CsvExportService.exportStaff(staffList, context),
                    icon: const Icon(Icons.file_download_outlined, size: 16),
                    label: const Text('Export CSV', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // 4 Top KPI Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  if (w >= 1000) {
                    return Row(
                      children: [
                        Expanded(child: _buildStaffKpiCard('Total Staff', '$totalStaff', Icons.person_outline)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildStaffKpiCard('Present Today', '$presentCount', Icons.check)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildStaffKpiCard('On Leave', '$onLeaveCount', Icons.eco_outlined)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildStaffKpiCard('Attendance', '$attendancePercent%', Icons.grid_view_outlined)),
                      ],
                    );
                  } else if (w >= 600) {
                    final cardW = (w - 16) / 2;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        SizedBox(width: cardW, child: _buildStaffKpiCard('Total Staff', '$totalStaff', Icons.person_outline)),
                        SizedBox(width: cardW, child: _buildStaffKpiCard('Present Today', '$presentCount', Icons.check)),
                        SizedBox(width: cardW, child: _buildStaffKpiCard('On Leave', '$onLeaveCount', Icons.eco_outlined)),
                        SizedBox(width: cardW, child: _buildStaffKpiCard('Attendance', '$attendancePercent%', Icons.grid_view_outlined)),
                      ],
                    );
                  } else {
                    return Column(
                      children: [
                        _buildStaffKpiCard('Total Staff', '$totalStaff', Icons.person_outline),
                        const SizedBox(height: 12),
                        _buildStaffKpiCard('Present Today', '$presentCount', Icons.check),
                        const SizedBox(height: 12),
                        _buildStaffKpiCard('On Leave', '$onLeaveCount', Icons.eco_outlined),
                        const SizedBox(height: 12),
                        _buildStaffKpiCard('Attendance', '$attendancePercent%', Icons.grid_view_outlined),
                      ],
                    );
                  }
                },
              ),

              const SizedBox(height: 20),

              // Main Staff List / Attendance Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.line),
                  boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card Top: "Staff List" title on left, Refresh & "+ Add Staff" button (Admin only) on right
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Staff List', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.refresh, size: 18, color: AppTheme.muted),
                              tooltip: 'Reload staff from Supabase',
                              onPressed: () => service.syncAllFromSupabase(),
                            ),
                          ],
                        ),
                        if (service.isAdmin)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE11D48),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () => _showAddStaffDialog(context, service),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Staff', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Only Admin can create/edit staff profiles',
                              style: TextStyle(fontSize: 11.5, color: AppTheme.muted, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Toggle Tabs: [Staff List] / [Attendance] / [Shift Schedule / OT]
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildSubTabButton('Staff List', _activeTab == 'Staff List'),
                        _buildSubTabButton('Attendance', _activeTab == 'Attendance'),
                        _buildSubTabButton('Shift Schedule / OT', _activeTab == 'Shift Schedule / OT'),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // View Content
                    _activeTab == 'Staff List'
                        ? _buildStaffListTable(staffList, service)
                        : _activeTab == 'Attendance'
                            ? _buildAttendanceList(staffList, service)
                            : _buildShiftScheduleTab(staffList, service),
                  ],
                ),
              ),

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
      },
    );
  }

  // Top KPI Card
  Widget _buildStaffKpiCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFFE11D48), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                const Text(
                  '▲ 12.5% from last month',
                  style: TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubTabButton(String label, bool isActive) {
    return InkWell(
      onTap: () => setState(() => _activeTab = label),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF7F1D1D) : Colors.white, // Dark reddish/brown active
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isActive ? const Color(0xFF7F1D1D) : AppTheme.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: isActive ? Colors.white : AppTheme.muted,
          ),
        ),
      ),
    );
  }

  // Staff Table (matching reference image & stretching to fit container width)
  Widget _buildStaffListTable(List<StaffMember> staffList, SupabaseService service) {
    if (staffList.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        alignment: Alignment.center,
        child: const Text('No staff members registered.', style: TextStyle(color: AppTheme.muted)),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double minTableWidth = 720;
        final double effectiveWidth = math.max(constraints.maxWidth, minTableWidth);

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: effectiveWidth),
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 8,
              dataRowMinHeight: 52,
              dataRowMaxHeight: 56,
              headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
              columns: const [
                DataColumn(label: SizedBox(width: 80, child: Text('ID', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                DataColumn(label: SizedBox(width: 140, child: Text('Name', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                DataColumn(label: SizedBox(width: 120, child: Text('Role', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                DataColumn(label: SizedBox(width: 130, child: Text('Shift', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                DataColumn(label: SizedBox(width: 100, child: Text('Status', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
                DataColumn(label: SizedBox(width: 100, child: Text('Action', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.muted)))),
              ],
              rows: staffList.asMap().entries.map((entry) {
                final idx = entry.key;
                final s = entry.value;
                final staffId = s.id != null ? 'STF-${s.id.toString().padLeft(3, '0')}' : 'STF-${(idx + 1).toString().padLeft(3, '0')}';
                final isOnLeave = s.status.toLowerCase() == 'on leave';

                return DataRow(
                  cells: [
                    DataCell(SizedBox(width: 80, child: Text(staffId, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)))),
                    DataCell(SizedBox(width: 140, child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink)))),
                    DataCell(SizedBox(width: 120, child: Text(s.role, style: const TextStyle(fontSize: 12.5, color: AppTheme.ink)))),
                    DataCell(SizedBox(width: 130, child: Text(s.shift.isNotEmpty ? s.shift : '10 AM – 6 PM', style: const TextStyle(fontSize: 12.5, color: AppTheme.ink)))),
                    DataCell(
                      SizedBox(
                        width: 100,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isOnLeave ? const Color(0xFFFEF3C7) : const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isOnLeave ? 'On Leave' : 'Present',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isOnLeave ? const Color(0xFFB45309) : const Color(0xFF047857),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 100,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            side: const BorderSide(color: AppTheme.line),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed: () => setState(() => _selectedStaff = s),
                          child: const Text('View Profile', style: TextStyle(fontSize: 11.5, color: AppTheme.ink)),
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
    );
  }

  // Attendance Checklist Tab
  Widget _buildAttendanceList(List<StaffMember> staffList, SupabaseService service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mark Daily Attendance (Tap to Toggle Status)',
          style: TextStyle(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 12),
        ...staffList.asMap().entries.map((entry) {
          final s = entry.value;
          final isPresent = s.status.toLowerCase() != 'on leave';

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: isPresent ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                  child: Text(s.name.isNotEmpty ? s.name[0].toUpperCase() : 'S', style: TextStyle(fontWeight: FontWeight.bold, color: isPresent ? const Color(0xFF047857) : const Color(0xFFB45309))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink)),
                      Text('${s.role} · ${s.shift}', style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                    ],
                  ),
                ),
                Switch(
                  value: isPresent,
                  activeThumbColor: const Color(0xFF10B981),
                  onChanged: (val) async {
                    final newStatus = val ? 'Present' : 'On Leave';
                    setState(() {
                      s.status = newStatus;
                    });
                    await service.recordStaffAttendance(
                      StaffAttendanceEntry(
                        id: 'ATT-${const Uuid().v4().substring(0, 8)}',
                        staffKey: service.staffRecordKey(s),
                        staffName: s.name,
                        date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                        status: newStatus,
                      ),
                      staffMember: s,
                    );
                  },
                ),
                const SizedBox(width: 8),
                Text(
                  isPresent ? 'Present' : 'On Leave',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isPresent ? const Color(0xFF047857) : const Color(0xFFB45309)),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildShiftScheduleTab(List<StaffMember> staffList, SupabaseService service) {
    final shifts = service.staffShiftLogs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            const Text(
              'Daily Shift Times (Alternate Staff, Replacement & Overtime Work)',
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            if (service.isAdmin && staffList.isNotEmpty)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onPressed: () => showAssignShiftDialog(context, service),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Assign Day Shift / OT', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (shifts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.line),
            ),
            child: const Text(
              'No alternate, replacement, or overtime shifts assigned yet.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          )
        else
          ...shifts.map((shift) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.line),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: shift.shiftType == 'Overtime'
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      shift.shiftType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: shift.shiftType == 'Overtime'
                            ? AppTheme.danger
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${shift.staffName} · ${shift.date} · ${shift.shiftTime}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink),
                        ),
                        if (shift.replacedStaffName.isNotEmpty || shift.overtimeHours > 0 || shift.notes.isNotEmpty)
                          Text(
                            [
                              if (shift.replacedStaffName.isNotEmpty) 'Replacing: ${shift.replacedStaffName}',
                              if (shift.overtimeHours > 0) 'OT: ${shift.overtimeHours} hrs',
                              if (shift.notes.isNotEmpty) shift.notes,
                            ].join(' · '),
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                          ),
                      ],
                    ),
                  ),
                  if (service.isAdmin)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      tooltip: 'Remove Shift Entry',
                      onPressed: () => service.deleteStaffShift(shift.id),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // Add Staff Dialog (Admin Only)
  void _showAddStaffDialog(BuildContext context, SupabaseService service) {
    if (!service.isAdmin) return;
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final shiftCtrl = TextEditingController(text: '10 AM – 6 PM');
    final salaryCtrl = TextEditingController(text: '18000');
    final passCtrl = TextEditingController();
    String role = 'Cashier';
    Set<String> selectedScreens = StaffMember.defaultPermissionsForRole(role).toSet();
    String errorMsg = '';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Create Staff Profile & Access', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Staff Name')),
                      const SizedBox(height: 10),
                      TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Staff Email (used for login)',
                          hintText: 'staff@restaurant.com',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: passCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Password (min 6 chars, share with staff)',
                          hintText: 'Minimum 6 characters',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: role,
                              decoration: const InputDecoration(labelText: 'Role'),
                              items: ['Manager', 'Cashier', 'Chef', 'Kitchen Staff', 'Server', 'Waiter'].map((r) {
                                return DropdownMenuItem(value: r, child: Text(r));
                              }).toList(),
                              onChanged: (val) {
                                if (val == null) return;
                                setDlgState(() {
                                  role = val;
                                  selectedScreens = StaffMember.defaultPermissionsForRole(val).toSet();
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: phoneCtrl,
                              decoration: const InputDecoration(labelText: 'Phone Number'),
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: shiftCtrl,
                              decoration: const InputDecoration(labelText: 'Shift Timing'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: salaryCtrl,
                              decoration: const InputDecoration(labelText: 'Salary (₹)'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Authorized Screens (Staff will only see selected screens):',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.ink),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: PosScreens.all.map((screen) {
                          final isSelected = selectedScreens.contains(screen.key);
                          return FilterChip(
                            label: Text(screen.title, style: const TextStyle(fontSize: 11.5)),
                            selected: isSelected,
                            selectedColor: AppTheme.orange.withValues(alpha: 0.2),
                            checkmarkColor: AppTheme.orange,
                            onSelected: (val) {
                              setDlgState(() {
                                if (val) {
                                  selectedScreens.add(screen.key);
                                } else {
                                  selectedScreens.remove(screen.key);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      if (errorMsg.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(errorMsg, style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE11D48), foregroundColor: Colors.white),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final staffName = nameCtrl.text.trim();
                          final staffEmail = emailCtrl.text.trim();
                          final staffPass = passCtrl.text.trim();
                          if (staffName.isEmpty || !staffEmail.contains('@') || staffPass.length < 6) {
                            setDlgState(() {
                              errorMsg = 'Name, valid Email, and Password (min 6 characters) are required.';
                            });
                            return;
                          }
                          if (selectedScreens.isEmpty) {
                            setDlgState(() {
                              errorMsg = 'Select at least one authorized screen.';
                            });
                            return;
                          }
                          setDlgState(() {
                            isSaving = true;
                            errorMsg = '';
                          });
                          final newStaff = StaffMember(
                            name: staffName,
                            email: staffEmail,
                            phone: phoneCtrl.text.trim(),
                            role: role,
                            shift: shiftCtrl.text.trim(),
                            salary: double.tryParse(salaryCtrl.text.trim()) ?? 0,
                            loginId: staffEmail,
                            password: staffPass,
                            status: 'Present',
                            permissions: selectedScreens.toList(),
                          );
                          final dbErr = await service.addOrUpdateStaff(newStaff, registerAuth: true);
                          if (!ctx.mounted) return;
                          if (dbErr != null) {
                            setDlgState(() {
                              isSaving = false;
                              errorMsg = 'Failed to save in staff table: $dbErr';
                            });
                            return;
                          }
                          Navigator.pop(ctx);
                          final creds =
                              'POS Login Details for $staffName\nEmail: $staffEmail\nPassword: $staffPass';
                          final authOk = service.lastAuthSucceeded;
                          final authMsg = service.lastAuthNotice.isNotEmpty
                              ? service.lastAuthNotice
                              : 'Saved "$staffName" to staff table & Supabase Auth.';
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: authOk ? AppTheme.success : Colors.red,
                              duration: const Duration(seconds: 7),
                              content: Text(
                                authOk
                                    ? authMsg
                                    : 'Saved "$staffName" in staff table, BUT Supabase Auth failed: $authMsg',
                              ),
                              action: SnackBarAction(
                                label: 'Copy',
                                textColor: Colors.white,
                                onPressed: () => Clipboard.setData(ClipboardData(text: creds)),
                              ),
                            ),
                          );
                        },
                  child: Text(isSaving ? 'Creating...' : 'Create Staff'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditStaffDialog(BuildContext context, SupabaseService service, StaffMember staff) {
    if (!service.isAdmin) return;
    final nameCtrl = TextEditingController(text: staff.name);
    final emailCtrl = TextEditingController(text: staff.effectiveEmail);
    final passCtrl = TextEditingController(text: staff.password);
    final phoneCtrl = TextEditingController(text: staff.phone);
    final shiftCtrl = TextEditingController(text: staff.shift);
    final salaryCtrl = TextEditingController(text: staff.salary.toStringAsFixed(0));
    const roleOptions = ['Admin', 'Manager', 'Cashier', 'Chef', 'Kitchen Staff', 'Server', 'Waiter'];
    String role = roleOptions.contains(staff.role) ? staff.role : 'Cashier';
    Set<String> selectedScreens = staff.permissions.toSet();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Edit ${staff.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Staff Name')),
                      const SizedBox(height: 10),
                      TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email (used for login)'),
                      ),
                      const SizedBox(height: 10),
                      TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Password')),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: role,
                              decoration: const InputDecoration(labelText: 'Role'),
                              items: roleOptions.map((r) {
                                return DropdownMenuItem(value: r, child: Text(r));
                              }).toList(),
                              onChanged: (val) => setDlgState(() => role = val!),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(controller: shiftCtrl, decoration: const InputDecoration(labelText: 'Shift Timing')),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(controller: salaryCtrl, decoration: const InputDecoration(labelText: 'Salary (₹)')),
                          ),
                        ],
                      ),
                      if (role.toLowerCase() != 'admin') ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Authorized Screens:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.ink),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: PosScreens.all.map((screen) {
                            final isSelected = selectedScreens.contains(screen.key);
                            return FilterChip(
                              label: Text(screen.title, style: const TextStyle(fontSize: 11.5)),
                              selected: isSelected,
                              selectedColor: AppTheme.orange.withValues(alpha: 0.2),
                              checkmarkColor: AppTheme.orange,
                              onSelected: (val) {
                                setDlgState(() {
                                  if (val) {
                                    selectedScreens.add(screen.key);
                                  } else {
                                    selectedScreens.remove(screen.key);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE11D48), foregroundColor: Colors.white),
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) return;
                    staff.name = nameCtrl.text.trim();
                    staff.email = emailCtrl.text.trim();
                    staff.loginId = emailCtrl.text.trim();
                    staff.hasRealEmail = emailCtrl.text.trim().contains('@');
                    if (passCtrl.text.trim().isNotEmpty) {
                      staff.password = passCtrl.text.trim();
                    }
                    staff.phone = phoneCtrl.text.trim();
                    staff.role = role;
                    staff.shift = shiftCtrl.text.trim();
                    staff.salary = double.tryParse(salaryCtrl.text.trim()) ?? staff.salary;
                    staff.permissions = role.toLowerCase() == 'admin'
                        ? PosScreens.all.map((s) => s.key).toList()
                        : selectedScreens.toList();
                    final err = await service.addOrUpdateStaff(
                      staff,
                      registerAuth: staff.email.contains('@') && staff.password.length >= 6,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      final ok = err == null && service.lastAuthSucceeded;
                      final msg = err ??
                          (service.lastAuthNotice.isNotEmpty
                              ? (service.lastAuthSucceeded
                                  ? service.lastAuthNotice
                                  : 'Saved ${staff.name} in staff table, BUT Supabase Auth failed: ${service.lastAuthNotice}')
                              : 'Updated ${staff.name} in staff table & Supabase Auth.');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: ok ? AppTheme.success : Colors.red,
                          duration: const Duration(seconds: 6),
                          content: Text(msg),
                        ),
                      );
                    }
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
