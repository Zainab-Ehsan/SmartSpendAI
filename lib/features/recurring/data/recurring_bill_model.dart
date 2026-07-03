import 'package:cloud_firestore/cloud_firestore.dart';

class RecurringBillModel {
  final String id;
  final String title;
  final double amount;
  final String currency;
  final String category;
  final int dueDay;
  final bool isActive;
  final String note;
  final String? lastPaidMonth;
  final String? lastPaidExpenseId;
  final DateTime? lastPaidAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const RecurringBillModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.category,
    required this.dueDay,
    required this.isActive,
    required this.note,
    this.lastPaidMonth,
    this.lastPaidExpenseId,
    this.lastPaidAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RecurringBillModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return RecurringBillModel(
      id: doc.id,
      title: data['title'] ?? '',
      amount: _toDouble(data['amount']),
      currency: data['currency'] ?? 'PKR',
      category: data['category'] ?? 'Bills',
      dueDay: _toInt(data['dueDay']),
      isActive: data['isActive'] ?? true,
      note: data['note'] ?? '',
      lastPaidMonth: data['lastPaidMonth'],
      lastPaidExpenseId: data['lastPaidExpenseId'],
      lastPaidAt: _timestampToDate(data['lastPaidAt']),
      createdAt: _timestampToDate(data['createdAt']),
      updatedAt: _timestampToDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    final data = <String, dynamic>{
      'title': title.trim(),
      'amount': amount,
      'currency': currency.trim().toUpperCase(),
      'category': category.trim(),
      'dueDay': dueDay,
      'isActive': isActive,
      'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (lastPaidMonth != null) {
      data['lastPaidMonth'] = lastPaidMonth;
    }

    if (lastPaidExpenseId != null) {
      data['lastPaidExpenseId'] = lastPaidExpenseId;
    }

    if (lastPaidAt != null) {
      data['lastPaidAt'] = Timestamp.fromDate(lastPaidAt!);
    }

    return data;
  }

  Map<String, dynamic> toUpdateMap() {
    final data = <String, dynamic>{
      'title': title.trim(),
      'amount': amount,
      'currency': currency.trim().toUpperCase(),
      'category': category.trim(),
      'dueDay': dueDay,
      'isActive': isActive,
      'note': note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (lastPaidMonth != null) {
      data['lastPaidMonth'] = lastPaidMonth;
    }

    if (lastPaidExpenseId != null) {
      data['lastPaidExpenseId'] = lastPaidExpenseId;
    }

    if (lastPaidAt != null) {
      data['lastPaidAt'] = Timestamp.fromDate(lastPaidAt!);
    }

    return data;
  }

  RecurringBillModel copyWith({
    String? id,
    String? title,
    double? amount,
    String? currency,
    String? category,
    int? dueDay,
    bool? isActive,
    String? note,
    String? lastPaidMonth,
    String? lastPaidExpenseId,
    DateTime? lastPaidAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RecurringBillModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      dueDay: dueDay ?? this.dueDay,
      isActive: isActive ?? this.isActive,
      note: note ?? this.note,
      lastPaidMonth: lastPaidMonth ?? this.lastPaidMonth,
      lastPaidExpenseId: lastPaidExpenseId ?? this.lastPaidExpenseId,
      lastPaidAt: lastPaidAt ?? this.lastPaidAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isPaidThisMonth {
    return lastPaidMonth == currentMonthKey();
  }

  int get daysUntilDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final safeDueDay = dueDay.clamp(1, 28);

    var dueDate = DateTime(now.year, now.month, safeDueDay);

    if (dueDate.isBefore(today)) {
      dueDate = DateTime(now.year, now.month + 1, safeDueDay);
    }

    return dueDate.difference(today).inDays;
  }

  bool get isDueSoon {
    return isActive && !isPaidThisMonth && daysUntilDue <= 7;
  }

  bool get isDueToday {
    return isActive && !isPaidThisMonth && daysUntilDue == 0;
  }

  static String currentMonthKey() {
    return monthKeyFromDate(DateTime.now());
  }

  static String monthKeyFromDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value.toDouble();

    if (value is double) return value;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0;
  }

  static int _toInt(dynamic value) {
    if (value == null) return 1;

    if (value is int) return value.clamp(1, 28);

    if (value is num) return value.toInt().clamp(1, 28);

    return int.tryParse(value.toString())?.clamp(1, 28) ?? 1;
  }

  static DateTime? _timestampToDate(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) return value.toDate();

    if (value is DateTime) return value;

    return null;
  }
}