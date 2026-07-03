import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/currency_repository.dart';

final currencyDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: const {
        'Accept': 'application/json',
      },
    ),
  );
});

final currencyRepositoryProvider = Provider<CurrencyRepository>((ref) {
  final dio = ref.watch(currencyDioProvider);

  return CurrencyRepository(
    dio: dio,
  );
});

final supportedCurrenciesProvider = FutureProvider<List<String>>((ref) async {
  final repository = ref.watch(currencyRepositoryProvider);

  return repository.getSupportedCurrencies();
});