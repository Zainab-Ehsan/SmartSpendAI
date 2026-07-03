import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetModel {
  final String id;
  final String monthKey;
  final double monthlyLimit;
  final double alertThreshold;
  final String currency;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const BudgetModel({
    required this.id,
    required this.monthKey,
    required this.monthlyLimit,
    required this.alertThreshold,
    required this.currency,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toCreateMap() {
    return {
      'monthKey': monthKey,
      'monthlyLimit': monthlyLimit,
      'alertThreshold': alertThreshold,
      'currency': currency,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'monthKey': monthKey,
      'monthlyLimit': monthlyLimit,
      'alertThreshold': alertThreshold,
      'currency': currency,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory BudgetModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return BudgetModel(
      id: doc.id,
      monthKey: data['monthKey'] ?? doc.id,
      monthlyLimit: _toDouble(data['monthlyLimit']),
      alertThreshold: _toDouble(data['alertThreshold'] ?? 0.8),
      currency: data['currency'] ?? 'PKR',
      createdAt: _timestampToDate(data['createdAt']),
      updatedAt: _timestampToDate(data['updatedAt']),
    );
  }

  static String monthKeyFromDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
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