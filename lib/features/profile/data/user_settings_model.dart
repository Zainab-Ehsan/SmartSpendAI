import 'package:cloud_firestore/cloud_firestore.dart';

class UserSettingsModel {
  final String baseCurrency;
  final DateTime? updatedAt;

  const UserSettingsModel({
    required this.baseCurrency,
    this.updatedAt,
  });

  factory UserSettingsModel.defaultSettings() {
    return const UserSettingsModel(
      baseCurrency: 'PKR',
    );
  }

  factory UserSettingsModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return UserSettingsModel(
      baseCurrency: data['baseCurrency'] ?? 'PKR',
      updatedAt: _timestampToDate(data['updatedAt']),
    );
  }

  static List<String> get supportedBaseCurrencies {
    return const [
      'PKR',
      'USD',
      'GBP',
      'EUR',
      'AED',
      'SAR',
      'INR',
      'CAD',
      'AUD',
      'TRY',
    ];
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