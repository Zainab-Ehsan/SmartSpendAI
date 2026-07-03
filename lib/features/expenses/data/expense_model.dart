import 'package:cloud_firestore/cloud_firestore.dart';

enum ExpenseType {
  expense,
  income,
}

class ExpenseModel {
  final String id;
  final String title;

  final double amount;
  final String currency;

  final String baseCurrency;
  final double convertedAmount;
  final double exchangeRate;

  final String category;
  final ExpenseType type;
  final String? note;
  final DateTime date;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ExpenseModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.baseCurrency,
    required this.convertedAmount,
    required this.exchangeRate,
    required this.category,
    required this.type,
    required this.date,
    this.note,
    this.createdAt,
    this.updatedAt,
  });

  bool get isIncome => type == ExpenseType.income;

  bool get isExpense => type == ExpenseType.expense;

  Map<String, dynamic> toCreateMap() {
    return {
      'title': title,
      'amount': amount,
      'currency': currency,
      'baseCurrency': baseCurrency,
      'convertedAmount': convertedAmount,
      'exchangeRate': exchangeRate,
      'category': category,
      'type': type.name,
      'note': note,
      'date': Timestamp.fromDate(date),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'title': title,
      'amount': amount,
      'currency': currency,
      'baseCurrency': baseCurrency,
      'convertedAmount': convertedAmount,
      'exchangeRate': exchangeRate,
      'category': category,
      'type': type.name,
      'note': note,
      'date': Timestamp.fromDate(date),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory ExpenseModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final amount = _toDouble(data['amount']);
    final currency = data['currency'] ?? 'PKR';
    final baseCurrency = data['baseCurrency'] ?? 'PKR';

    return ExpenseModel(
      id: doc.id,
      title: data['title'] ?? '',
      amount: amount,
      currency: currency,
      baseCurrency: baseCurrency,
      convertedAmount: _toDouble(
        data['convertedAmount'] ?? amount,
      ),
      exchangeRate: _toDouble(
        data['exchangeRate'] ?? 1,
      ),
      category: data['category'] ?? 'Other',
      type: ExpenseType.values.firstWhere(
        (item) => item.name == data['type'],
        orElse: () => ExpenseType.expense,
      ),
      note: data['note'],
      date: _timestampToDate(data['date']) ?? DateTime.now(),
      createdAt: _timestampToDate(data['createdAt']),
      updatedAt: _timestampToDate(data['updatedAt']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value.toDouble();

    if (value is double) return value;

    return double.tryParse(value.toString()) ?? 0;
  }

  static DateTime? _timestampToDate(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}