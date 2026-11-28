class StaffShiftEntry {
  final String id;
  final String staffKey;
  final String staffName;
  final String date; // yyyy-MM-dd
  final String shiftType; // Regular, Alternate, Replacement, Overtime
  final String shiftTime;
  final String replacedStaffName;
  final double overtimeHours;
  final String notes;

  const StaffShiftEntry({
    required this.id,
    required this.staffKey,
    required this.staffName,
    required this.date,
    this.shiftType = 'Regular',
    required this.shiftTime,
    this.replacedStaffName = '',
    this.overtimeHours = 0.0,
    this.notes = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'staff_key': staffKey,
        'staff_name': staffName,
        'shift_date': date,
        'shift_type': shiftType,
        'shift_time': shiftTime,
        'replaced_staff_name': replacedStaffName,
        'overtime_hours': overtimeHours,
        'notes': notes,
      };

  factory StaffShiftEntry.fromMap(Map<String, dynamic> map) => StaffShiftEntry(
        id: map['id']?.toString() ?? '',
        staffKey: map['staff_key']?.toString() ?? map['staff_name']?.toString().toLowerCase() ?? '',
        staffName: map['staff_name']?.toString() ?? '',
        date: map['shift_date']?.toString() ?? map['date']?.toString() ?? '',
        shiftType: map['shift_type']?.toString() ?? 'Regular',
        shiftTime: map['shift_time']?.toString() ?? '',
        replacedStaffName: map['replaced_staff_name']?.toString() ?? '',
        overtimeHours: (map['overtime_hours'] is num)
            ? (map['overtime_hours'] as num).toDouble()
            : double.tryParse(map['overtime_hours']?.toString() ?? '0') ?? 0.0,
        notes: map['notes']?.toString() ?? '',
      );
}

class StaffAttendanceEntry {
  final String id;
  final String staffKey;
  final String staffName;
  final String date; // yyyy-MM-dd
  final String status; // Present, Half Day, On Leave, Absent
  final String checkInTime;
  final String checkOutTime;
  final String notes;

  const StaffAttendanceEntry({
    required this.id,
    required this.staffKey,
    required this.staffName,
    required this.date,
    required this.status,
    this.checkInTime = '10:00 AM',
    this.checkOutTime = '6:00 PM',
    this.notes = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'staff_key': staffKey,
        'staff_name': staffName,
        'attendance_date': date,
        'status': status,
        'check_in_time': checkInTime,
        'check_out_time': checkOutTime,
        'notes': notes,
      };

  factory StaffAttendanceEntry.fromMap(Map<String, dynamic> map) => StaffAttendanceEntry(
        id: map['id']?.toString() ?? '',
        staffKey: map['staff_key']?.toString() ?? map['staff_name']?.toString().toLowerCase() ?? '',
        staffName: map['staff_name']?.toString() ?? '',
        date: map['attendance_date']?.toString() ?? map['date']?.toString() ?? '',
        status: map['status']?.toString() ?? 'Present',
        checkInTime: map['check_in_time']?.toString() ?? '',
        checkOutTime: map['check_out_time']?.toString() ?? '',
        notes: map['notes']?.toString() ?? '',
      );
}

class StaffPayoutEntry {
  final String id;
  final String staffKey;
  final String staffName;
  final String date; // yyyy-MM-dd
  final double amount;
  final String payoutType; // Monthly Salary, Advance, Overtime Bonus, Incentive
  final String paymentMode; // Bank Transfer, UPI, Cash
  final String notes;

  const StaffPayoutEntry({
    required this.id,
    required this.staffKey,
    required this.staffName,
    required this.date,
    required this.amount,
    this.payoutType = 'Monthly Salary',
    this.paymentMode = 'UPI',
    this.notes = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'staff_key': staffKey,
        'staff_name': staffName,
        'payout_date': date,
        'amount': amount,
        'payout_type': payoutType,
        'payment_mode': paymentMode,
        'notes': notes,
      };

  factory StaffPayoutEntry.fromMap(Map<String, dynamic> map) => StaffPayoutEntry(
        id: map['id']?.toString() ?? '',
        staffKey: map['staff_key']?.toString() ?? map['staff_name']?.toString().toLowerCase() ?? '',
        staffName: map['staff_name']?.toString() ?? '',
        date: map['payout_date']?.toString() ?? map['date']?.toString() ?? '',
        amount: (map['amount'] is num)
            ? (map['amount'] as num).toDouble()
            : double.tryParse(map['amount']?.toString() ?? '0') ?? 0.0,
        payoutType: map['payout_type']?.toString() ?? 'Monthly Salary',
        paymentMode: map['payment_mode']?.toString() ?? 'UPI',
        notes: map['notes']?.toString() ?? '',
      );
}

class StaffLeaveEntry {
  final String id;
  final String staffKey;
  final String staffName;
  final String fromDate;
  final String toDate;
  final String leaveType; // Casual Leave, Sick Leave, Half Day, Emergency
  final String status; // Approved, Pending, Rejected
  final String reason;

  const StaffLeaveEntry({
    required this.id,
    required this.staffKey,
    required this.staffName,
    required this.fromDate,
    required this.toDate,
    this.leaveType = 'Casual Leave',
    this.status = 'Approved',
    this.reason = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'staff_key': staffKey,
        'staff_name': staffName,
        'from_date': fromDate,
        'to_date': toDate,
        'leave_type': leaveType,
        'status': status,
        'reason': reason,
      };

  factory StaffLeaveEntry.fromMap(Map<String, dynamic> map) => StaffLeaveEntry(
        id: map['id']?.toString() ?? '',
        staffKey: map['staff_key']?.toString() ?? map['staff_name']?.toString().toLowerCase() ?? '',
        staffName: map['staff_name']?.toString() ?? '',
        fromDate: map['from_date']?.toString() ?? '',
        toDate: map['to_date']?.toString() ?? '',
        leaveType: map['leave_type']?.toString() ?? 'Casual Leave',
        status: map['status']?.toString() ?? 'Approved',
        reason: map['reason']?.toString() ?? '',
      );
}
