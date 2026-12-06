import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CurrencyConversionService', () {
    test('fetches live rates and converts MYR, inverse, and cross currencies',
        () async {
      var httpCalls = 0;
      final now = DateTime(2026, 12, 6, 10, 0);
      final client = MockClient((request) async {
        httpCalls++;
        expect(request.url.path, endsWith('/v1/exchange-rates'));
        return http.Response(
          jsonEncode({
            'base_currency': 'MYR',
            'effective_date': '2026-12-06',
            'stale': false,
            'rates': {
              'USD': 0.25,
              'SGD': 0.30,
              'EUR': 0.20,
            },
          }),
          200,
        );
      });

      final service = CurrencyConversionService(
        client: client,
        now: () => now,
      );

      // MYR -> USD: 100 * 0.25 = 25.00
      expect(await service.convertCurrency(100, 'MYR', 'USD'), 25.0);
      // Fresh memory cache should avoid duplicate HTTP calls
      // USD -> MYR: 25 * (1 / 0.25) = 100.00
      expect(await service.convertCurrency(25, 'USD', 'MYR'), 100.0);
      // Cross currency USD -> SGD: (0.30 / 0.25) = 1.2 * 10 = 12.00
      expect(await service.convertCurrency(10, 'USD', 'SGD'), 12.0);
      // Case-insensitive identity rate regression test
      expect(await service.getExchangeRate('myr', 'MYR'), 1.0);
      expect(await service.convertCurrency(12.345, 'usd', 'USD'), 12.35);

      expect(httpCalls, 1);
    });

    test('refetches once memory cache expires after 6 hours', () async {
      var httpCalls = 0;
      var currentTime = DateTime(2026, 12, 6, 9, 0);
      final client = MockClient((_) async {
        httpCalls++;
        return http.Response(
          jsonEncode({
            'base_currency': 'MYR',
            'effective_date': '2026-12-06',
            'stale': false,
            'rates': {'USD': httpCalls == 1 ? 0.25 : 0.28},
          }),
          200,
        );
      });

      final service = CurrencyConversionService(
        client: client,
        now: () => currentTime,
      );

      expect(await service.getExchangeRate('MYR', 'USD'), 0.25);
      expect(httpCalls, 1);

      // Still fresh within 5 hours
      currentTime = DateTime(2026, 12, 6, 14, 0);
      expect(await service.getExchangeRate('MYR', 'USD'), 0.25);
      expect(httpCalls, 1);

      // Expired at 6 hours
      currentTime = DateTime(2026, 12, 6, 15, 0);
      expect(await service.getExchangeRate('MYR', 'USD'), 0.28);
      expect(httpCalls, 2);
    });

    test(
        'falls back to fresh SharedPreferences cache on HTTP 500 and throws when cache missing or older than 7 days',
        () async {
      var currentTime = DateTime(2026, 12, 6, 12, 0);
      SharedPreferences.setMockInitialValues({
        'exchange_rates_MYR': jsonEncode({
          'rates': {'USD': 0.24},
          'effective_date': '2026-12-04',
          'cached_at': '2026-12-04T12:00:00.000',
          'stale': false,
        }),
      });

      final failingClient = MockClient((_) async => http.Response('error', 500));
      final service = CurrencyConversionService(
        client: failingClient,
        now: () => currentTime,
      );

      // Cache within 7 days is usable as fallback
      expect(await service.convertCurrency(100, 'MYR', 'USD'), 24.0);

      // Advance beyond 7 days -> expired cache cannot be used, throws CurrencyConversionException
      await service.clearCache();
      SharedPreferences.setMockInitialValues({
        'exchange_rates_MYR': jsonEncode({
          'rates': {'USD': 0.24},
          'effective_date': '2026-11-20',
          'cached_at': '2026-11-20T12:00:00.000',
          'stale': false,
        }),
      });

      final expiredService = CurrencyConversionService(
        client: failingClient,
        now: () => currentTime,
      );
      await expectLater(
        expiredService.convertCurrency(100, 'MYR', 'USD'),
        throwsA(isA<CurrencyConversionException>()),
      );

      // Missing cache + HTTP failure throws
      await expiredService.clearCache();
      await expectLater(
        expiredService.convertCurrency(100, 'MYR', 'USD'),
        throwsA(isA<CurrencyConversionException>()),
      );
    });

    test('validates invalid JSON, Malaysia UTC+8 effective_date, and non-downgrade',
        () async {
      // At 2026-12-06 18:00 UTC -> Malaysia time (UTC+8) is 2026-12-07 02:00.
      final utcLateNight = DateTime.utc(2026, 12, 6, 18, 0);
      final futureDateClient = MockClient((_) async => http.Response(
            jsonEncode({
              'base_currency': 'MYR',
              'effective_date': '2026-12-07',
              'stale': false,
              'rates': {'USD': 0.25},
            }),
            200,
          ));

      final malaysiaDateService = CurrencyConversionService(
        client: futureDateClient,
        now: () => utcLateNight,
      );
      // Should succeed because Malaysia UTC+8 calendar day is 2026-12-07
      expect(await malaysiaDateService.getExchangeRate('MYR', 'USD'), 0.25);

      // Invalid payload rejects
      final invalidService = CurrencyConversionService(
        client: MockClient((_) async => http.Response('{"base_currency":"USD"}', 200)),
        now: () => utcLateNight,
      );
      await invalidService.clearCache();
      await expectLater(
        invalidService.getExchangeRates(),
        throwsA(isA<FormatException>()),
      );

      // Non-downgrade protection: stale older effective_date does not overwrite newer cache
      SharedPreferences.setMockInitialValues({
        'exchange_rates_MYR': jsonEncode({
          'rates': {'USD': 0.26},
          'effective_date': '2026-12-06',
          'cached_at': '2026-12-06T08:00:00.000',
          'stale': false,
        }),
      });
      var callCount = 0;
      final downgradeClient = MockClient((_) async {
        callCount++;
        return http.Response(
          jsonEncode({
            'base_currency': 'MYR',
            'effective_date': '2026-12-05',
            'stale': true,
            'rates': {'USD': 0.21},
          }),
          200,
        );
      });
      final nonDowngradeService = CurrencyConversionService(
        client: downgradeClient,
        now: () => DateTime(2026, 12, 6, 16, 0), // >6h after cached_at so refetches
      );
      final rates = await nonDowngradeService.getExchangeRates();
      expect(callCount, 1);
      expect(rates['USD'], 0.26);
    });

    test(
        'areRatesStale() returns false right after fetching even past 06:00 AM and refreshRates emits callbacks',
        () async {
      // Regression test: evening time after 06:00 AM
      final evening = DateTime(2026, 12, 6, 20, 30);
      final service = CurrencyConversionService(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'base_currency': 'MYR',
                'effective_date': '2026-12-06',
                'stale': false,
                'rates': {'USD': 0.25},
              }),
              200,
            )),
        now: () => evening,
      );

      final events = <({String message, bool isError, bool isLoading, bool isSuccess})>[];
      final ok = await service.refreshRates(
        onStatus: (message,
            {bool isError = false,
            bool isLoading = false,
            bool isSuccess = false}) {
          events.add((
            message: message,
            isError: isError,
            isLoading: isLoading,
            isSuccess: isSuccess,
          ));
        },
      );

      expect(ok, isTrue);
      expect(events.first.isLoading, isTrue);
      expect(events.last.isSuccess, isTrue);
      expect(await service.areRatesStale(), isFalse);
      expect(await service.getLastUpdateTime(), evening);
    });
  });
}
