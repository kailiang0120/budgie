import 'package:flutter/foundation.dart';

import '../../../di/injection_container.dart' as di;
import '../../../domain/services/expense_extraction_service.dart';
import '../../models/expense_detection_models.dart';
import '../network/connectivity_service.dart';
import 'budgie_api_client.dart';

/// Filters likely payment notifications locally; the API validates expenses.
class ExpenseExtractionServiceImpl implements ExpenseExtractionService {
  static final ExpenseExtractionServiceImpl _instance =
      ExpenseExtractionServiceImpl._internal();
  factory ExpenseExtractionServiceImpl() => _instance;
  ExpenseExtractionServiceImpl._internal();

  BudgieApiClient? _apiClient;
  ConnectivityService? _connectivityService;
  bool _isInitialized = false;

  Future<void> _ensureInitialized() async {
    if (_isInitialized) return;
    _apiClient = di.sl<BudgieApiClient>();
    _connectivityService = di.sl<ConnectivityService>();
    await _apiClient!.initialize();
    _isInitialized = true;
  }

  @override
  Future<bool> isHealthy() async {
    try {
      await _ensureInitialized();
      final health = await _apiClient!.checkServicesHealth();
      return health['expense_detection'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> classifyNotification({
    required String title,
    required String content,
    String? source,
    String? packageName,
  }) async {
    final text = '$title $content'.toLowerCase();
    final hasAmount = RegExp(
      r'(?:\b(?:rm|myr)\s?\d|\b\d+[.,]\d{2}\b|\$\s?\d)',
    ).hasMatch(text);
    final hasPaymentContext = RegExp(
      r'bank|wallet|payment|card|transaction|receipt|merchant|purchase|paid|charged|debit',
    ).hasMatch('${source ?? ''} ${packageName ?? ''} $text');
    return hasAmount && hasPaymentContext;
  }

  @override
  Future<ExpenseExtractionResult?> extractExpenseDetails({
    required String title,
    required String content,
    required String source,
    String? packageName,
    Map<String, dynamic>? additionalContext,
    required List<String> availableCategories,
    DateTime? timestamp,
  }) async {
    try {
      if (title.trim().isEmpty && content.trim().isEmpty) return null;
      await _ensureInitialized();
      if (_connectivityService != null &&
          !await _connectivityService!.isConnected) {
        return null;
      }
      final request = NotificationApiRequest(
        title: title,
        content: content,
        timestamp: timestamp ?? DateTime.now(),
        source: source,
        packageName: packageName,
      );
      final response = await _apiClient!.extractExpenseFromNotification(
        request: request,
      );
      if (response['success'] != true) return null;
      final extractionData = response['extraction_result'] is Map
          ? Map<String, dynamic>.from(response['extraction_result'] as Map)
          : Map<String, dynamic>.from(response)..remove('success');
      return ExpenseExtractionResult.fromJson(extractionData);
    } catch (error) {
      debugPrint('Expense extraction request failed: $error');
      return null;
    }
  }

  void dispose() {
    _apiClient = null;
    _connectivityService = null;
    _isInitialized = false;
  }
}
