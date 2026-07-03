import 'package:cloud_firestore/cloud_firestore.dart';

class SavingsGoalModel {
  final String id;
  final String title;
  final double targetAmount;
  final double savedAmount;
  final String currency;
  final String note;
  final DateTime? targetDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SavingsGoalModel({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    required this.currency,
    required this.note,
    required this.targetDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SavingsGoalModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return SavingsGoalModel(
      id: doc.id,
      title: data['title'] ?? '',
      targetAmount: _toDouble(data['targetAmount']),
      savedAmount: _toDouble(data['savedAmount']),
      currency: data['currency'] ?? 'PKR',
      note: data['note'] ?? '',
      targetDate: _timestampToDate(data['targetDate']),
      createdAt: _timestampToDate(data['createdAt']),
      updatedAt: _timestampToDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'title': title.trim(),
      'targetAmount': targetAmount,
      'savedAmount': savedAmount,
      'currency': currency.trim().toUpperCase(),
      'note': note.trim(),
      'targetDate':
          targetDate == null ? null : Timestamp.fromDate(targetDate!),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'title': title.trim(),
      'targetAmount': targetAmount,
      'savedAmount': savedAmount,
      'currency': currency.trim().toUpperCase(),
      'note': note.trim(),
      'targetDate':
          targetDate == null ? null : Timestamp.fromDate(targetDate!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  SavingsGoalModel copyWith({
    String? id,
    String? title,
    double? targetAmount,
    double? savedAmount,
    String? currency,
    String? note,
    DateTime? targetDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      currency: currency ?? this.currency,
      note: note ?? this.note,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  double get remainingAmount {
    final remaining = targetAmount - savedAmount;

    if (remaining < 0) return 0;

    return remaining;
  }

  double get progressRatio {
    if (targetAmount <= 0) return 0;

    return (savedAmount / targetAmount).clamp(0.0, 1.0);
  }

  bool get isCompleted {
    return targetAmount > 0 && savedAmount >= targetAmount;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value.toDouble();

    if (value is double) return value;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0;
  }

  static DateTime? _timestampToDate(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) return value.toDate();

    if (value is DateTime) return value;

    return null;
  }
}