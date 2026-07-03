import 'dart:async';

import 'package:dio/dio.dart';

import 'exchange_rate_model.dart';

class CurrencyRepository {
  final Dio _dio;

  CurrencyRepository({
    required Dio dio,
  }) : _dio = dio;

  static const String _baseUrl = 'https://open.er-api.com/v6/latest';

  Future<ExchangeRateModel> getExchangeRate({
    required String baseCurrency,
    required String targetCurrency,
    required double amount,
  }) async {
    final base = baseCurrency.trim().toUpperCase();
    final target = targetCurrency.trim().toUpperCase();

    if (base == target) {
      return ExchangeRateModel.sameCurrency(
        currency: base,
        amount: amount,
      );
    }

    try {
      final response = await _dio.get(
        '$_baseUrl/$base',
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException(
            'Exchange rate request timed out. Please try again.',
          );
        },
      );

      final data = response.data;

      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid response received from currency API.');
      }

      final result = data['result'];

      if (result != 'success') {
        final errorType = data['error-type'] ?? 'unknown error';
        throw Exception('Currency API error: $errorType');
      }

      return ExchangeRateModel.fromOpenExchangeResponse(
        data: data,
        baseCurrency: base,
        targetCurrency: target,
        amount: amount,
      );
    } on DioException catch (e) {
      throw Exception(_handleDioError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<List<String>> getSupportedCurrencies() async {
    try {
      final response = await _dio.get(
        '$_baseUrl/USD',
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException(
            'Currency list request timed out. Please try again.',
          );
        },
      );

      final data = response.data;

      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid currency list response.');
      }

      final result = data['result'];

      if (result != 'success') {
        final errorType = data['error-type'] ?? 'unknown error';
        throw Exception('Currency API error: $errorType');
      }

      final rates = data['rates'];

      if (rates is! Map<String, dynamic>) {
        throw Exception('Invalid rates list received from currency API.');
      }

      final currencies = rates.keys.map((e) => e.toString()).toSet();

      currencies.add('USD');

      final sortedCurrencies = currencies.toList()..sort();

      return sortedCurrencies;
    } on DioException catch (e) {
      throw Exception(_handleDioError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  String _handleDioError(DioException e) {
    final statusCode = e.response?.statusCode;

    if (statusCode == 400) {
      return 'Invalid currency request.';
    }

    if (statusCode == 404) {
      return 'Currency rate not found.';
    }

    if (statusCode == 429) {
      return 'Too many requests. Please try again later.';
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'Connection timed out. Please check your internet.';
    }

    if (e.type == DioExceptionType.connectionError) {
      return 'No internet connection or exchange-rate API is unreachable.';
    }

    return e.message ?? 'Exchange rate API error.';
  }
}