class ExchangeRateModel {
  final String baseCurrency;
  final String targetCurrency;
  final double rate;
  final double amount;
  final double convertedAmount;
  final DateTime fetchedAt;

  const ExchangeRateModel({
    required this.baseCurrency,
    required this.targetCurrency,
    required this.rate,
    required this.amount,
    required this.convertedAmount,
    required this.fetchedAt,
  });

  factory ExchangeRateModel.sameCurrency({
    required String currency,
    required double amount,
  }) {
    return ExchangeRateModel(
      baseCurrency: currency,
      targetCurrency: currency,
      rate: 1,
      amount: amount,
      convertedAmount: amount,
      fetchedAt: DateTime.now(),
    );
  }

  factory ExchangeRateModel.fromOpenExchangeResponse({
    required Map<String, dynamic> data,
    required String baseCurrency,
    required String targetCurrency,
    required double amount,
  }) {
    final rates = data['rates'];

    if (rates is! Map<String, dynamic>) {
      throw Exception('Invalid rates data received from currency API.');
    }

    final rateValue = rates[targetCurrency];

    if (rateValue == null) {
      throw Exception('$targetCurrency rate is not available.');
    }

    final rate = _toDouble(rateValue);

    if (rate <= 0) {
      throw Exception('Invalid exchange rate received.');
    }

    return ExchangeRateModel(
      baseCurrency: baseCurrency,
      targetCurrency: targetCurrency,
      rate: rate,
      amount: amount,
      convertedAmount: amount * rate,
      fetchedAt: DateTime.now(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is int) return value.toDouble();

    if (value is double) return value;

    return double.tryParse(value.toString()) ?? 0;
  }
}