import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/app_config.dart';

class CurrencyConversionException implements Exception {
  final String fromCurrency;
  final String toCurrency;

  const CurrencyConversionException(this.fromCurrency, this.toCurrency);

  @override
  String toString() =>
      'No exchange rate available from $fromCurrency to $toCurrency';
}

class _BackendExchangeRates {
  const _BackendExchangeRates(this.rates, this.effectiveDate, this.stale);
  final Map<String, double> rates;
  final DateTime effectiveDate;
  final bool stale;
}

/// Fetches backend-provided MYR exchange rates and keeps a dated offline cache.
class CurrencyConversionService {
  CurrencyConversionService({http.Client? client, DateTime Function()? now})
      : _client = client ?? http.Client(),
        _now = now ?? DateTime.now;

  static const String _apiBaseUrl = AppConfig.apiBaseUrl;
  static const String _apiVersion = AppConfig.apiVersion;
  static const String _cacheKey = 'exchange_rates_MYR';
  static const int _cacheExpirationHours = 6;
  static const List<String> _supportedCurrencies = [
    'USD',
    'EUR',
    'SGD',
    'CNY',
    'AUD',
    'IDR',
  ];

  final http.Client _client;
  final DateTime Function() _now;
  Map<String, double>? _memoryRates;
  DateTime? _effectiveDate;
  DateTime? _cachedAt;
  bool _backendStale = true;

  Future<Map<String, double>> getExchangeRates() async {
    if (_hasFreshMemoryCache) {
      return _memoryRates!;
    }
    try {
      final response = await _client.get(
          Uri.parse('$_apiBaseUrl/$_apiVersion/exchange-rates'),
          headers: const {
            'Accept': 'application/json'
          }).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw StateError(
            'Exchange rate service returned ${response.statusCode}');
      }
      final parsed = _parseBackendResponse(response.body);
      await _storeRates(parsed.rates, parsed.effectiveDate,
          stale: parsed.stale);
      return _memoryRates ?? parsed.rates;
    } catch (_) {
      final cached = await _readCachedRates();
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<double?> getExchangeRate(
      String fromCurrency, String toCurrency) async {
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return 1;
    final rates = await getExchangeRates();
    if (from == 'MYR') return rates[to];
    if (to == 'MYR') {
      final rate = rates[from];
      return rate == null ? null : 1 / rate;
    }
    final fromRate = rates[from];
    final toRate = rates[to];
    return fromRate == null || toRate == null ? null : toRate / fromRate;
  }

  Future<double> convertCurrency(
      double amount, String fromCurrency, String toCurrency) async {
    if (fromCurrency.toUpperCase() == toCurrency.toUpperCase()) {
      return _formatAmount(amount);
    }
    try {
      final rate = await getExchangeRate(fromCurrency, toCurrency);
      if (rate == null || !rate.isFinite || rate <= 0) {
        throw CurrencyConversionException(fromCurrency, toCurrency);
      }
      return _formatAmount(amount * rate);
    } on CurrencyConversionException {
      rethrow;
    } catch (_) {
      throw CurrencyConversionException(fromCurrency, toCurrency);
    }
  }

  double _formatAmount(double amount) =>
      double.parse(amount.toStringAsFixed(2));

  bool get _hasFreshMemoryCache =>
      _memoryRates != null &&
      _cachedAt != null &&
      _effectiveDate != null &&
      _now().difference(_cachedAt!).inHours < _cacheExpirationHours &&
      _now().difference(_effectiveDate!).inDays <= 7;

  _BackendExchangeRates _parseBackendResponse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (data['base_currency'] != 'MYR' ||
        data['rates'] is! Map ||
        data['stale'] is! bool) {
      throw const FormatException('Invalid exchange rate response');
    }
    final rates = (data['rates'] as Map).map<String, double>((key, value) {
      if (value is! num || !value.isFinite || value <= 0) {
        throw const FormatException('Invalid exchange rate value');
      }
      return MapEntry(key.toString().toUpperCase(), value.toDouble());
    });
    if (rates.isEmpty) {
      throw const FormatException('No exchange rates returned');
    }
    final date = DateTime.parse(data['effective_date'] as String);
    final malaysiaNow = _now().toUtc().add(const Duration(hours: 8));
    final today =
        DateTime(malaysiaNow.year, malaysiaNow.month, malaysiaNow.day);
    if (date.isAfter(today) || today.difference(date).inDays > 7) {
      throw const FormatException(
          'Exchange rates are outside the usable date range');
    }
    return _BackendExchangeRates(rates, date, data['stale'] as bool);
  }

  Future<void> _storeRates(Map<String, double> rates, DateTime effectiveDate,
      {required bool stale}) async {
    final existing = await _readCachedRates();
    if (existing != null &&
        _effectiveDate != null &&
        _effectiveDate!.isAfter(effectiveDate)) {
      return;
    }
    _memoryRates = rates;
    _cachedAt = _now();
    _effectiveDate =
        DateTime(effectiveDate.year, effectiveDate.month, effectiveDate.day);
    _backendStale = stale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _cacheKey,
        jsonEncode({
          'rates': rates,
          'effective_date': _effectiveDate!.toIso8601String().split('T').first,
          'cached_at': _cachedAt!.toIso8601String(),
          'stale': stale,
        }));
  }

  Future<Map<String, double>?> _readCachedRates() async {
    if (_hasFreshMemoryCache) {
      return _memoryRates;
    }
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_cacheKey);
    if (value == null) return null;
    try {
      final cache = jsonDecode(value) as Map<String, dynamic>;
      final cachedAt = DateTime.parse(cache['cached_at'] as String);
      final effectiveDate = DateTime.parse(cache['effective_date'] as String);
      final malaysiaNow = _now().toUtc().add(const Duration(hours: 8));
      final today =
          DateTime(malaysiaNow.year, malaysiaNow.month, malaysiaNow.day);
      if (effectiveDate.isAfter(today) ||
          today.difference(effectiveDate).inDays > 7) {
        return null;
      }
      final rates = (cache['rates'] as Map).map<String, double>((key, amount) {
        if (amount is! num || !amount.isFinite || amount <= 0) {
          throw const FormatException('Invalid cached exchange rate');
        }
        return MapEntry(key.toString(), amount.toDouble());
      });
      _memoryRates = rates;
      _cachedAt = cachedAt;
      _effectiveDate = effectiveDate;
      _backendStale = cache['stale'] as bool? ?? true;
      return rates;
    } catch (_) {
      return null;
    }
  }

  Future<bool> refreshRates({
    BuildContext? context,
    void Function(String message,
            {bool isError, bool isLoading, bool isSuccess})?
        onStatus,
  }) async {
    onStatus?.call('Updating exchange rates...', isLoading: true);
    try {
      final response = await _client.get(
          Uri.parse('$_apiBaseUrl/$_apiVersion/exchange-rates'),
          headers: const {
            'Accept': 'application/json'
          }).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) throw StateError('Request failed');
      final parsed = _parseBackendResponse(response.body);
      if (parsed.stale) {
        onStatus?.call('Exchange rates are still stale', isError: true);
        return false;
      }
      await _storeRates(parsed.rates, parsed.effectiveDate, stale: false);
      onStatus?.call('Exchange rates updated', isSuccess: true);
      return true;
    } catch (_) {
      onStatus?.call('Unable to update exchange rates', isError: true);
      return false;
    }
  }

  Future<DateTime?> getLastUpdateTime() async {
    await _readCachedRates();
    return _cachedAt ?? _effectiveDate;
  }

  List<String> getSupportedCurrencies() => List.of(_supportedCurrencies);

  Future<bool> areRatesStale() async {
    await _readCachedRates();
    final timestamp = _cachedAt ?? _effectiveDate;
    return timestamp == null ||
        _backendStale ||
        _now().difference(timestamp).inHours >= _cacheExpirationHours;
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    _memoryRates = null;
    _cachedAt = null;
    _effectiveDate = null;
    _backendStale = true;
  }
}
