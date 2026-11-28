import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/staff_member.dart';
import '../models/staff_records.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class StaffProfileView extends StatefulWidget {
  final StaffMember staff;
  final VoidCallback onBack;
  final VoidCallback onEditStaff;
  final VoidCallback? onDeleteStaff;

  const StaffProfileView({
    super.key,
    required this.staff,
    required this.onBack,
    required this.onEditStaff,
    this.onDeleteStaff,
  });

  @override
  State<StaffProfileView> createState() => _StaffProfileViewState();
}

class _StaffProfileViewState extends State<StaffProfileView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _selectedTabIndex = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int idx) {
    setState(() {
      _selectedTabIndex = idx;
      _tabController.animateTo(idx);
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();
    final currencySymbol = service.settings.currencySymbol.isNotEmpty ? service.settings.currencySymbol : '₹';
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 2,
    );

    final staff = widget.staff;
    final shifts = service.shiftsForStaff(staff);
    final attendance = service.attendanceForStaff(staff);
    final payouts = service.payoutsForStaff(staff);
    final leaves = service.leavesForStaff(staff);

    final double totalPaid = payouts.fold(0.0, (sum, p) => sum + p.amount);
    final double totalOvertimeHrs = shifts.fold(0.0, (sum, s) => sum + s.overtimeHours);
    final int presentDays = attendance.where((a) => a.status.toLowerCase() == 'present' || a.status.toLowerCase() == 'half day').length;
    final int alternateOrReplacementCount = shifts.where((s) => s.shiftType == 'Alternate' || s.shiftType == 'Replacement').length;
    final allowedTitles = staff.isAdmin
        ? 'Full POS Access (All Screens)'
        : PosScreens.all.where((s) => staff.permissions.contains(s.key)).map((s) => s.title).join(', ');

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Back Bar
          Row(
            children: [
              InkWell(
                onTap: widget.onBack,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back, size: 18, color: AppTheme.orange),
                      SizedBox(width: 6),
                      Text(
                        'Back to Staff Directory',
                        style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.orange, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (widget.onDeleteStaff != null && service.isAdmin && !staff.isAdmin)
                TextButton.icon(
                  onPressed: widget.onDeleteStaff,
                  icon: const Icon(Icons.delete_outline, size: 17, color: Colors.red),
                  label: const Text('Delete Staff', style: TextStyle(color: Colors.red, fontSize: 12.5)),
                ),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.muted),
                tooltip: 'Close Profile',
                onPressed: widget.onBack,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Top Profile Header Card
          _buildHeaderCard(
            context: context,
            service: service,
            staff: staff,
            currencyFormat: currencyFormat,
            totalPaid: totalPaid,
            presentDays: presentDays,
            leavesCount: leaves.length,
            alternateOrReplacementCount: alternateOrReplacementCount,
            totalOvertimeHrs: totalOvertimeHrs,
            allowedTitles: allowedTitles,
          ),

          const SizedBox(height: 20),

          // Horizontal Tabs
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.line, width: 1.5)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTabItem('Overview', 0),
                  _buildTabItem('Attendance & Shifts', 1),
                  _buildTabItem('Payouts', 2),
                  _buildTabItem('Leaves', 3),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          IndexedStack(
            index: _selectedTabIndex,
            children: [
              _buildOverviewTab(
                context: context,
                service: service,
                staff: staff,
                currencyFormat: currencyFormat,
                shifts: shifts,
                attendance: attendance,
                payouts: payouts,
                leaves: leaves,
                totalPaid: totalPaid,
                presentDays: presentDays,
                alternateOrReplacementCount: alternateOrReplacementCount,
                totalOvertimeHrs: totalOvertimeHrs,
              ),
              _buildAttendanceShiftsTab(
                context: context,
                service: service,
                staff: staff,
                shifts: shifts,
                attendance: attendance,
              ),
              _buildPayoutsTab(
                context: context,
                service: service,
                staff: staff,
                payouts: payouts,
                totalPaid: totalPaid,
                currencyFormat: currencyFormat,
              ),
              _buildLeavesTab(
                context: context,
                service: service,
                staff: staff,
                leaves: leaves,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, int index) {
    final isSelected = _selectedTabIndex == index;
    return InkWell(
      onTap: () => _selectTab(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppTheme.orange : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppTheme.orange : AppTheme.muted,
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard({
    required BuildContext context,
    required SupabaseService service,
    required StaffMember staff,
    required NumberFormat currencyFormat,
    required double totalPaid,
    required int presentDays,
    required int leavesCount,
    required int alternateOrReplacementCount,
    required double totalOvertimeHrs,
    required String allowedTitles,
  }) {
    final isOnLeave = staff.status.toLowerCase() == 'on leave';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 950;

          final leftColumn = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFEDD5), Color(0xFFFDBA74)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [BoxShadow(color: Color(0x15000000), blurRadius: 6, offset: Offset(0, 2))],
                ),
                alignment: Alignment.center,
                child: Text(
                  staff.name.isNotEmpty ? staff.name[0].toUpperCase() : 'S',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.orange),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(staff.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ink)),
                    const SizedBox(height: 6),
                    if (staff.phone.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined, size: 14, color: AppTheme.muted),
                          const SizedBox(width: 6),
                          Text('+91 ${staff.phone}', style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)),
                        ],
                      ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.email_outlined, size: 14, color: AppTheme.muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            staff.effectiveEmail,
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.muted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            staff.role,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: isOnLeave ? const Color(0xFFFEE2E2) : AppTheme.successBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            staff.status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isOnLeave ? AppTheme.danger : AppTheme.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (service.isAdmin) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          side: const BorderSide(color: AppTheme.line),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: widget.onEditStaff,
                        icon: const Icon(Icons.edit_outlined, size: 14, color: AppTheme.ink),
                        label: const Text('Edit Staff & Access', style: TextStyle(fontSize: 12, color: AppTheme.ink)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );

          final middleColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _summaryLine('Monthly Salary', currencyFormat.format(staff.salary)),
              const SizedBox(height: 10),
              _summaryLine('Total Paid', currencyFormat.format(totalPaid)),
              const SizedBox(height: 10),
              _summaryLine('Attendance Logged', '$presentDays days · $leavesCount leaves'),
              const SizedBox(height: 10),
              _summaryLine('Base / Extra Shifts', '${staff.shift.isNotEmpty ? staff.shift : '10 AM – 6 PM'} ($alternateOrReplacementCount alt · ${totalOvertimeHrs.toStringAsFixed(1)}h OT)'),
            ],
          );

          final rightColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Quick Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.ink)),
              const SizedBox(height: 10),
              if (service.isAdmin) ...[
                _quickActionBtn(Icons.check_circle_outline, 'Mark Attendance', () => showMarkAttendanceDialog(context, service, staff)),
                const SizedBox(height: 6),
                _quickActionBtn(Icons.schedule_outlined, 'Add Day Shift / Replacement / OT', () => showAssignShiftDialog(context, service, staff: staff)),
                const SizedBox(height: 6),
                _quickActionBtn(Icons.payments_outlined, 'Record Payout', () => showRecordPayoutDialog(context, service, staff)),
                const SizedBox(height: 6),
                _quickActionBtn(Icons.event_busy_outlined, 'Add Leave', () => showAddLeaveDialog(context, service, staff)),
                const SizedBox(height: 6),
              ],
              _quickActionBtn(Icons.copy_outlined, 'Copy Credentials', () {
                final creds = 'POS Login Details for ${staff.name}\nEmail: ${staff.effectiveEmail}\nPassword: ${staff.password}\nAllowed Screens: $allowedTitles';
                Clipboard.setData(ClipboardData(text: creds));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Copied login details for ${staff.name}')),
                );
              }),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                leftColumn,
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 14),
                middleColumn,
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 14),
                rightColumn,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: leftColumn),
              Container(width: 1, height: 180, color: AppTheme.line, margin: const EdgeInsets.symmetric(horizontal: 24)),
              Expanded(flex: 4, child: middleColumn),
              Container(width: 1, height: 180, color: AppTheme.line, margin: const EdgeInsets.symmetric(horizontal: 24)),
              Expanded(flex: 4, child: rightColumn),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryLine(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppTheme.muted),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _quickActionBtn(IconData icon, String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        side: const BorderSide(color: AppTheme.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 15, color: AppTheme.ink),
      label: Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.ink), overflow: TextOverflow.ellipsis),
    );
  }

  Widget _buildOverviewTab({
    required BuildContext context,
    required SupabaseService service,
    required StaffMember staff,
    required NumberFormat currencyFormat,
    required List<StaffShiftEntry> shifts,
    required List<StaffAttendanceEntry> attendance,
    required List<StaffPayoutEntry> payouts,
    required List<StaffLeaveEntry> leaves,
    required double totalPaid,
    required int presentDays,
    required int alternateOrReplacementCount,
    required double totalOvertimeHrs,
  }) {
    final double remainingSalary = math.max(0.0, staff.salary - totalPaid);
    final double salaryProgress = staff.salary > 0 ? (totalPaid / staff.salary).clamp(0.0, 1.0) : 0.0;
    final allowedScreens = staff.isAdmin
        ? PosScreens.all.map((s) => s.title).toList()
        : PosScreens.all.where((s) => staff.permissions.contains(s.key)).map((s) => s.title).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cardW = w >= 1100 ? (w - 48) / 4 : (w >= 680 ? (w - 16) / 2 : w);

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            // Card 1: Attendance & Shift Summary
            SizedBox(
              width: cardW,
              child: _overviewCard(
                title: 'Attendance & Shifts',
                child: Column(
                  children: [
                    _summaryLine('Current Status', staff.status),
                    const SizedBox(height: 8),
                    _summaryLine('Present Days Logged', '$presentDays'),
                    const SizedBox(height: 8),
                    _summaryLine('Leave Requests', '${leaves.length}'),
                    const SizedBox(height: 8),
                    _summaryLine('Alternate / Replacement', '$alternateOrReplacementCount shifts'),
                    const SizedBox(height: 8),
                    _summaryLine('Overtime Hours', '${totalOvertimeHrs.toStringAsFixed(1)} hrs'),
                  ],
                ),
              ),
            ),

            // Card 2: Salary & Payout Summary
            SizedBox(
              width: cardW,
              child: _overviewCard(
                title: 'Payout Summary',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currencyFormat.format(totalPaid),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.ink),
                    ),
                    const SizedBox(height: 2),
                    Text('Total Paid (${payouts.length} payouts)', style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: salaryProgress,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFF3F4F6),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.orange),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      staff.salary > 0
                          ? '${currencyFormat.format(remainingSalary)} remaining of ${currencyFormat.format(staff.salary)}'
                          : 'No base monthly salary set',
                      style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 34),
                        side: const BorderSide(color: AppTheme.line),
                      ),
                      onPressed: () => _selectTab(2),
                      child: const Text('View Payout Details', style: TextStyle(fontSize: 12, color: AppTheme.ink)),
                    ),
                  ],
                ),
              ),
            ),

            // Card 3: Access & Recent Shifts
            SizedBox(
              width: cardW,
              child: _overviewCard(
                title: 'Access & Shift Schedule',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staff.isAdmin ? 'Full Admin Access' : '${allowedScreens.length} Allowed Screens',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.ink),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      allowedScreens.isEmpty ? 'None' : allowedScreens.take(5).join(', ') + (allowedScreens.length > 5 ? ' +${allowedScreens.length - 5} more' : ''),
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      shifts.isEmpty
                          ? 'No alternate or OT shifts scheduled yet.'
                          : 'Latest: ${shifts.first.date} · ${shifts.first.shiftType} (${shifts.first.shiftTime})',
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.ink, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 34),
                        side: const BorderSide(color: AppTheme.line),
                      ),
                      onPressed: () => _selectTab(1),
                      child: const Text('View Shifts & Attendance', style: TextStyle(fontSize: 12, color: AppTheme.ink)),
                    ),
                  ],
                ),
              ),
            ),

            // Card 4: Payout Trend Graph
            SizedBox(
              width: cardW,
              child: _overviewCard(
                title: 'Payout History Graph',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currencyFormat.format(totalPaid),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.success),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 92,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _StaffPayoutTrendPainter(payouts: payouts, fallbackSalary: staff.salary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _overviewCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppTheme.ink)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildAttendanceShiftsTab({
    required BuildContext context,
    required SupabaseService service,
    required StaffMember staff,
    required List<StaffShiftEntry> shifts,
    required List<StaffAttendanceEntry> attendance,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          children: [
            const Text('Daily Shifts (Alternate / Replacement / Overtime) & Attendance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            if (service.isAdmin)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showMarkAttendanceDialog(context, service, staff),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Mark Attendance'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
                    onPressed: () => showAssignShiftDialog(context, service, staff: staff),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Day Shift / OT'),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Shift Times (Alternate, Replacement & Overtime)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              const SizedBox(height: 10),
              if (shifts.isEmpty)
                const Text('No daily alternate, replacement, or overtime shifts recorded yet.', style: TextStyle(color: AppTheme.muted, fontSize: 12.5))
              else
                ...shifts.map((s) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                    child: Row(
                      children: [
                        _typeBadge(s.shiftType),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${s.date} · ${s.shiftTime}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              if (s.replacedStaffName.isNotEmpty || s.overtimeHours > 0 || s.notes.isNotEmpty)
                                Text(
                                  [
                                    if (s.replacedStaffName.isNotEmpty) 'Replacing: ${s.replacedStaffName}',
                                    if (s.overtimeHours > 0) 'OT: ${s.overtimeHours} hrs',
                                    if (s.notes.isNotEmpty) s.notes,
                                  ].join(' · '),
                                  style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                                ),
                            ],
                          ),
                        ),
                        if (service.isAdmin)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                            onPressed: () => service.deleteStaffShift(s.id),
                          ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Attendance History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              const SizedBox(height: 10),
              if (attendance.isEmpty)
                const Text('No daily attendance entries recorded yet.', style: TextStyle(color: AppTheme.muted, fontSize: 12.5))
              else
                ...attendance.map((a) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                    child: Row(
                      children: [
                        _typeBadge(a.status),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.date, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text(
                                'In: ${a.checkInTime.isNotEmpty ? a.checkInTime : '—'} · Out: ${a.checkOutTime.isNotEmpty ? a.checkOutTime : '—'}${a.notes.isNotEmpty ? ' · ${a.notes}' : ''}',
                                style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPayoutsTab({
    required BuildContext context,
    required SupabaseService service,
    required StaffMember staff,
    required List<StaffPayoutEntry> payouts,
    required double totalPaid,
    required NumberFormat currencyFormat,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Salary & Bonus Payouts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('Total Paid: ${currencyFormat.format(totalPaid)} · Monthly Salary: ${currencyFormat.format(staff.salary)}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                ],
              ),
              if (service.isAdmin)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
                  onPressed: () => showRecordPayoutDialog(context, service, staff),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Record Payout'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (payouts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No payouts recorded yet for this staff member.', style: TextStyle(color: AppTheme.muted)),
            )
          else
            ...payouts.map((p) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                child: Row(
                  children: [
                    _typeBadge(p.payoutType),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${p.date} · ${p.paymentMode}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          if (p.notes.isNotEmpty)
                            Text(p.notes, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                        ],
                      ),
                    ),
                    Text(
                      currencyFormat.format(p.amount),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.success),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLeavesTab({
    required BuildContext context,
    required SupabaseService service,
    required StaffMember staff,
    required List<StaffLeaveEntry> leaves,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Leave History (${leaves.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              if (service.isAdmin)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
                  onPressed: () => showAddLeaveDialog(context, service, staff),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Leave'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (leaves.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No leave records found.', style: TextStyle(color: AppTheme.muted)),
            )
          else
            ...leaves.map((l) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                child: Row(
                  children: [
                    _typeBadge(l.status),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${l.leaveType} (${l.fromDate} → ${l.toDate})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          if (l.reason.isNotEmpty)
                            Text(l.reason, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                        ],
                      ),
                    ),
                    if (service.isAdmin)
                      DropdownButton<String>(
                        value: ['Approved', 'Pending', 'Rejected'].contains(l.status) ? l.status : 'Approved',
                        underline: const SizedBox.shrink(),
                        items: ['Approved', 'Pending', 'Rejected']
                            .map((st) => DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) service.updateStaffLeaveStatus(l.id, val);
                        },
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _typeBadge(String text) {
    final lower = text.toLowerCase();
    final isPositive = lower == 'present' || lower == 'approved' || lower == 'regular' || lower == 'monthly salary';
    final isWarning = lower == 'alternate' || lower == 'replacement' || lower == 'overtime' || lower == 'pending' || lower == 'half day';
    final Color bg = isPositive ? AppTheme.successBg : (isWarning ? const Color(0xFFFEF3C7) : AppTheme.dangerBg);
    final Color fg = isPositive ? AppTheme.success : (isWarning ? const Color(0xFFB45309) : AppTheme.danger);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
    );
  }
}

void showAssignShiftDialog(
  BuildContext context,
  SupabaseService service, {
  StaffMember? staff,
}) {
  if (!service.isAdmin || service.staff.isEmpty) return;
  StaffMember selectedStaff = staff ?? service.staff.first;
  String shiftType = 'Alternate';
  final dateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final timeCtrl = TextEditingController(text: selectedStaff.shift.isNotEmpty ? selectedStaff.shift : '2:00 PM – 10:00 PM');
  final replacingCtrl = TextEditingController();
  final otHoursCtrl = TextEditingController(text: '2.0');
  final notesCtrl = TextEditingController();

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        title: const Text('Assign Day Shift / Alternate / OT', style: TextStyle(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (staff == null) ...[
                  DropdownButtonFormField<StaffMember>(
                    initialValue: selectedStaff,
                    decoration: const InputDecoration(labelText: 'Staff Member'),
                    items: service.staff.map((s) => DropdownMenuItem(value: s, child: Text('${s.name} (${s.role})'))).toList(),
                    onChanged: (v) {
                      if (v != null) setDlgState(() => selectedStaff = v);
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(child: TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)'))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: shiftType,
                        decoration: const InputDecoration(labelText: 'Shift Type'),
                        items: ['Regular', 'Alternate', 'Replacement', 'Overtime']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDlgState(() => shiftType = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: timeCtrl, decoration: const InputDecoration(labelText: 'Shift Time (e.g. 2 PM – 10 PM)')),
                if (shiftType == 'Alternate' || shiftType == 'Replacement') ...[
                  const SizedBox(height: 10),
                  TextField(controller: replacingCtrl, decoration: const InputDecoration(labelText: 'Replacing / Covering For Staff')),
                ],
                if (shiftType == 'Overtime') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: otHoursCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Overtime Hours'),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
            onPressed: () async {
              if (dateCtrl.text.trim().isEmpty || timeCtrl.text.trim().isEmpty) return;
              await service.recordStaffShift(
                StaffShiftEntry(
                  id: 'SHF-${const Uuid().v4().substring(0, 8)}',
                  staffKey: service.staffRecordKey(selectedStaff),
                  staffName: selectedStaff.name,
                  date: dateCtrl.text.trim(),
                  shiftType: shiftType,
                  shiftTime: timeCtrl.text.trim(),
                  replacedStaffName: (shiftType == 'Alternate' || shiftType == 'Replacement') ? replacingCtrl.text.trim() : '',
                  overtimeHours: shiftType == 'Overtime' ? (double.tryParse(otHoursCtrl.text.trim()) ?? 0.0) : 0.0,
                  notes: notesCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Shift'),
          ),
        ],
      ),
    ),
  );
}

void showMarkAttendanceDialog(BuildContext context, SupabaseService service, StaffMember staff) {
  if (!service.isAdmin) return;
  String status = 'Present';
  final dateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final inCtrl = TextEditingController(text: '10:00 AM');
  final outCtrl = TextEditingController(text: '6:00 PM');
  final notesCtrl = TextEditingController();

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        title: Text('Mark Attendance — ${staff.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ['Present', 'Half Day', 'On Leave', 'Absent'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) {
                    if (v != null) setDlgState(() => status = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: inCtrl, decoration: const InputDecoration(labelText: 'Check In'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: outCtrl, decoration: const InputDecoration(labelText: 'Check Out'))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await service.recordStaffAttendance(
                StaffAttendanceEntry(
                  id: 'ATT-${const Uuid().v4().substring(0, 8)}',
                  staffKey: service.staffRecordKey(staff),
                  staffName: staff.name,
                  date: dateCtrl.text.trim(),
                  status: status,
                  checkInTime: inCtrl.text.trim(),
                  checkOutTime: outCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                ),
                staffMember: staff,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Attendance'),
          ),
        ],
      ),
    ),
  );
}

void showRecordPayoutDialog(BuildContext context, SupabaseService service, StaffMember staff) {
  if (!service.isAdmin) return;
  final dateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final amountCtrl = TextEditingController(text: staff.salary > 0 ? staff.salary.toStringAsFixed(0) : '');
  final notesCtrl = TextEditingController();
  String payoutType = 'Monthly Salary';
  String mode = 'UPI';

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        title: Text('Record Payout — ${staff.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: payoutType,
                        decoration: const InputDecoration(labelText: 'Payout Type'),
                        items: ['Monthly Salary', 'Advance', 'Overtime Bonus', 'Incentive']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDlgState(() => payoutType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: mode,
                        decoration: const InputDecoration(labelText: 'Mode'),
                        items: ['UPI', 'Bank Transfer', 'Cash'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: (v) {
                          if (v != null) setDlgState(() => mode = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
              if (amt <= 0) return;
              await service.recordStaffPayout(
                StaffPayoutEntry(
                  id: 'PAY-${const Uuid().v4().substring(0, 8)}',
                  staffKey: service.staffRecordKey(staff),
                  staffName: staff.name,
                  date: dateCtrl.text.trim(),
                  amount: amt,
                  payoutType: payoutType,
                  paymentMode: mode,
                  notes: notesCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Payout'),
          ),
        ],
      ),
    ),
  );
}

void showAddLeaveDialog(BuildContext context, SupabaseService service, StaffMember staff) {
  if (!service.isAdmin) return;
  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final fromCtrl = TextEditingController(text: today);
  final toCtrl = TextEditingController(text: today);
  final reasonCtrl = TextEditingController();
  String leaveType = 'Casual Leave';
  String status = 'Approved';

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        title: Text('Add Leave — ${staff.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: TextField(controller: fromCtrl, decoration: const InputDecoration(labelText: 'From Date'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: toCtrl, decoration: const InputDecoration(labelText: 'To Date'))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: leaveType,
                        decoration: const InputDecoration(labelText: 'Leave Type'),
                        items: ['Casual Leave', 'Sick Leave', 'Half Day', 'Emergency']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDlgState(() => leaveType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: ['Approved', 'Pending', 'Rejected'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) {
                          if (v != null) setDlgState(() => status = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await service.recordStaffLeave(
                StaffLeaveEntry(
                  id: 'LVE-${const Uuid().v4().substring(0, 8)}',
                  staffKey: service.staffRecordKey(staff),
                  staffName: staff.name,
                  fromDate: fromCtrl.text.trim(),
                  toDate: toCtrl.text.trim(),
                  leaveType: leaveType,
                  status: status,
                  reason: reasonCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Leave'),
          ),
        ],
      ),
    ),
  );
}

class _StaffPayoutTrendPainter extends CustomPainter {
  final List<StaffPayoutEntry> payouts;
  final double fallbackSalary;

  _StaffPayoutTrendPainter({required this.payouts, required this.fallbackSalary});

  @override
  void paint(Canvas canvas, Size size) {
    final values = payouts.isNotEmpty
        ? payouts.reversed.map((p) => p.amount).toList()
        : [0.0, fallbackSalary * 0.5, fallbackSalary];
    final pointsData = values.length == 1 ? [0.0, values.first] : values;
    final maxVal = math.max(1.0, pointsData.fold(0.0, math.max));

    final points = <Offset>[];
    for (int i = 0; i < pointsData.length; i++) {
      final x = (i / (pointsData.length - 1)) * size.width;
      final y = size.height - 10 - ((pointsData[i] / maxVal) * (size.height - 20));
      points.add(Offset(x, y));
    }

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    final fill = Path()
      ..moveTo(points.first.dx, size.height)
      ..lineTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      line.lineTo(points[i].dx, points[i].dy);
      fill.lineTo(points[i].dx, points[i].dy);
    }
    fill.lineTo(points.last.dx, size.height);
    fill.close();

    canvas.drawPath(fill, Paint()..color = AppTheme.success.withValues(alpha: 0.14));
    canvas.drawPath(
      line,
      Paint()
        ..color = AppTheme.success
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke,
    );
    for (final pt in points) {
      canvas.drawCircle(pt, 4, Paint()..color = Colors.white);
      canvas.drawCircle(pt, 2.8, Paint()..color = AppTheme.success);
    }
  }

  @override
  bool shouldRepaint(covariant _StaffPayoutTrendPainter oldDelegate) =>
      oldDelegate.payouts.length != payouts.length || oldDelegate.fallbackSalary != fallbackSalary;
}
