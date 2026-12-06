import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:budgie/data/infrastructure/services/currency_conversion_service.dart';
import 'package:budgie/di/injection_container.dart' as di;
import 'package:budgie/presentation/utils/app_theme.dart';
import 'package:budgie/presentation/widgets/exchange_rate_status_widget.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget buildWidget() {
    return ScreenUtilInit(
      designSize: const Size(430, 952),
      minTextAdapt: true,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.getLightTheme(context),
        home: const Scaffold(
          body: Center(child: ExchangeRateStatusWidget()),
        ),
      ),
    );
  }

  group('ExchangeRateStatusWidget', () {
    testWidgets('shows unloaded state and refreshes when refresh icon is tapped',
        (tester) async {
      final now = DateTime(2026, 12, 6, 12, 0);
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
        now: () => now,
      );
      di.sl.registerSingleton<CurrencyConversionService>(service);

      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.text('Exchange rates not loaded'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);

      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(find.textContaining('Updated'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsNothing);
    });

    testWidgets('shows loaded state cleanly when fresh cache exists',
        (tester) async {
      final recent = DateTime.now().subtract(const Duration(minutes: 2));
      SharedPreferences.setMockInitialValues({
        'exchange_rates_MYR': jsonEncode({
          'rates': {'USD': 0.25},
          'effective_date':
              '${recent.year}-${recent.month.toString().padLeft(2, '0')}-${recent.day.toString().padLeft(2, '0')}',
          'cached_at': recent.toIso8601String(),
          'stale': false,
        }),
      });

      final service = CurrencyConversionService(
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      di.sl.registerSingleton<CurrencyConversionService>(service);

      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(find.textContaining('Updated'), findsOneWidget);
    });

    testWidgets('shows stale icon and allows refresh when rates are stale',
        (tester) async {
      final staleDate = DateTime.now().subtract(const Duration(hours: 8));
      SharedPreferences.setMockInitialValues({
        'exchange_rates_MYR': jsonEncode({
          'rates': {'USD': 0.25},
          'effective_date':
              '${staleDate.year}-${staleDate.month.toString().padLeft(2, '0')}-${staleDate.day.toString().padLeft(2, '0')}',
          'cached_at': staleDate.toIso8601String(),
          'stale': true,
        }),
      });

      final service = CurrencyConversionService(
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      di.sl.registerSingleton<CurrencyConversionService>(service);

      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });
  });
}
