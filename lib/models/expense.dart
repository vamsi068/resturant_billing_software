class ExpenseItem {
  final String id;
  String title;
  String category; // Salary, Rent, Maintenance, Utilities, Transport, Other
  double amount;
  String expenseDate;
  String notes;

  ExpenseItem({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.expenseDate,
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'amount': amount,
      'expense_date': expenseDate,
      'notes': notes,
    };
  }

  factory ExpenseItem.fromMap(Map<String, dynamic> map) {
    return ExpenseItem(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Other',
      amount: (map['amount'] is num) ? (map['amount'] as num).toDouble() : double.tryParse(map['amount'].toString()) ?? 0.0,
      expenseDate: map['expense_date']?.toString() ?? map['date']?.toString() ?? '',
      notes: map['notes']?.toString() ?? '',
    );
  }
}
