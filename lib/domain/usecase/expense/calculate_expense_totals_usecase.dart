import 'dart:collection';

import 'package:budgie/domain/entities/category.dart';

import '../../entities/expense.dart';
import '../../../data/infrastructure/services/settings_service.dart';
import '../../../data/infrastructure/services/currency_conversion_service.dart';

/// Use case for calculating expense totals and category totals
class CalculateExpenseTotalsUseCase {
  final SettingsService _settingsService;
  final CurrencyConversionService _currencyConversionService;

  String? _lastCacheKey;
  Map<String, double> _cachedCategoryTotals = const <String, double>{};
  UnmodifiableMapView<String, double> _cachedCategoryTotalsView =
      _emptyUnmodifiableMap;
  double _cachedTotal = 0.0;

  static final UnmodifiableMapView<String, double> _emptyUnmodifiableMap =
      UnmodifiableMapView(const <String, double>{});

  CalculateExpenseTotalsUseCase({
    required SettingsService settingsService,
    required CurrencyConversionService currencyConversionService,
  })  : _settingsService = settingsService,
        _currencyConversionService = currencyConversionService;

  Future<Map<String, double>> getCategoryTotals(List<Expense> expenses) async {
    if (expenses.isEmpty) {
      _resetCache(currency: _settingsService.currency, keySuffix: 'empty');
      return _emptyUnmodifiableMap;
    }

    final String targetCurrency = _settingsService.currency;
    final cacheKey = _buildCacheKey(expenses, targetCurrency);

    if (_lastCacheKey != cacheKey) {
      await _refreshCache(expenses, cacheKey, targetCurrency);
    }

    return _cachedCategoryTotalsView;
  }

  Future<double> getTotalExpenses(List<Expense> expenses) async {
    if (expenses.isEmpty) {
      _resetCache(currency: _settingsService.currency, keySuffix: 'empty');
      return 0.0;
    }

    final String targetCurrency = _settingsService.currency;
    final cacheKey = _buildCacheKey(expenses, targetCurrency);

    if (_lastCacheKey != cacheKey) {
      await _refreshCache(expenses, cacheKey, targetCurrency);
    }

    return _cachedTotal;
  }

  Future<void> _refreshCache(
    List<Expense> expenses,
    String cacheKey,
    String targetCurrency,
  ) async {
    final Map<String, double> categoryTotals = <String, double>{};
    double total = 0.0;

    for (final expense in expenses) {
      final double convertedAmount = expense.currency == targetCurrency
          ? expense.amount
          : await _currencyConversionService.convertCurrency(
              expense.amount, expense.currency, targetCurrency);
      final String categoryId = expense.category.id;

      categoryTotals[categoryId] =
          (categoryTotals[categoryId] ?? 0.0) + convertedAmount;
      total += convertedAmount;
    }

    _lastCacheKey = cacheKey;
    _cachedCategoryTotals = categoryTotals;
    _cachedCategoryTotalsView = UnmodifiableMapView(_cachedCategoryTotals);
    _cachedTotal = total;
  }

  void _resetCache({
    required String currency,
    required String keySuffix,
  }) {
    _lastCacheKey = '$currency|$keySuffix';
    _cachedCategoryTotals = const <String, double>{};
    _cachedCategoryTotalsView = _emptyUnmodifiableMap;
    _cachedTotal = 0.0;
  }

  String _buildCacheKey(List<Expense> expenses, String targetCurrency) {
    final buffer = StringBuffer(targetCurrency)
      ..write('|')
      ..write(expenses.length);

    for (final expense in expenses) {
      buffer
        ..write('|')
        ..write(expense.id)
        ..write('@')
        ..write(expense.amount.toStringAsFixed(4))
        ..write('#')
        ..write(expense.date.microsecondsSinceEpoch)
        ..write(':')
        ..write(expense.category.id)
        ..write('%')
        ..write(expense.currency);
    }

    return buffer.toString();
  }
}
