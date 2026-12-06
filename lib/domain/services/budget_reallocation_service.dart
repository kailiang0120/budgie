import 'package:flutter/foundation.dart';
import '../../domain/repositories/user_behavior_repository.dart';
import '../entities/budget.dart';
import '../entities/expense.dart';
import '../entities/category.dart' as entities;
import '../repositories/budget_repository.dart';
import '../repositories/expenses_repository.dart';
import '../repositories/goals_repository.dart';
import '../repositories/analysis_repository.dart';
import '../../data/models/budget_reallocation_models.dart';
import '../../data/models/spending_behavior_models.dart';
import '../../data/infrastructure/errors/app_error.dart';
import '../../data/infrastructure/services/budgie_api_client.dart';
import '../../data/infrastructure/services/settings_service.dart';
import '../usecase/budget/reallocate_budget_usecase.dart';

/// Service for intelligent budget reallocation using AI analysis.
///
/// This service analyzes spending patterns and budget utilization to provide
/// smart reallocation recommendations and automatically optimize budget distribution.
class BudgetReallocationService {
  final BudgetRepository _budgetRepository;
  final ExpensesRepository _expensesRepository;
  final UserBehaviorRepository _userBehaviorRepository;
  final GoalsRepository _goalsRepository;
  final AnalysisRepository _analysisRepository;
  final BudgieApiClient _apiClient;
  final SettingsService _settingsService;
  final ReallocateBudgetUseCase _reallocateBudgetUseCase;

  BudgetReallocationService({
    required BudgetRepository budgetRepository,
    required ExpensesRepository expensesRepository,
    required UserBehaviorRepository userBehaviorRepository,
    required GoalsRepository goalsRepository,
    required AnalysisRepository analysisRepository,
    required BudgieApiClient budgieApiClient,
    required SettingsService settingsService,
    required ReallocateBudgetUseCase reallocateBudgetUseCase,
  })  : _budgetRepository = budgetRepository,
        _expensesRepository = expensesRepository,
        _userBehaviorRepository = userBehaviorRepository,
        _goalsRepository = goalsRepository,
        _analysisRepository = analysisRepository,
        _apiClient = budgieApiClient,
        _settingsService = settingsService,
        _reallocateBudgetUseCase = reallocateBudgetUseCase;

  /// Analyze and reallocate budget for the given month.
  /// Returns the updated budget with AI-recommended reallocations applied.
  Future<Budget> reallocateBudget(String userId, String monthId) async {
    try {
      debugPrint(
          '🔄 BudgetReallocationService: Starting budget reallocation for $monthId');

      if (!_isValidMonthId(monthId)) {
        throw ReallocationException('Invalid month ID format: $monthId');
      }

      final currentBudget = await _budgetRepository.getBudget(monthId);
      if (currentBudget == null) {
        throw ReallocationException('Budget not found for month $monthId');
      }

      if (!_settingsService.autoBudget) {
        debugPrint(
            '🔄 Auto budget feature is disabled, returning current budget');
        return currentBudget;
      }

      final reallocationRequest =
          await _prepareAnalysisRequest(userId, monthId, currentBudget);

      final recommendations = await _getAIRecommendations(reallocationRequest);

      final optimizedBudget = await _applyRecommendations(
        currentBudget,
        recommendations,
        monthId,
      );

      debugPrint(
          '✅ BudgetReallocationService: Reallocation completed successfully');
      return optimizedBudget;
    } catch (e, stackTrace) {
      debugPrint('❌ BudgetReallocationService: Reallocation failed: $e');
      final error = AppError.from(e, stackTrace);
      error.log();
      rethrow;
    }
  }

  /// Get reallocation recommendations without applying them.
  Future<BudgetReallocationResponse> getReallocationRecommendations(
    String userId,
    String monthId,
  ) async {
    try {
      debugPrint(
          '🔍 BudgetReallocationService: Getting recommendations for $monthId');

      final currentBudget = await _budgetRepository.getBudget(monthId);
      if (currentBudget == null) {
        throw ReallocationException('Budget not found for month $monthId');
      }

      final request =
          await _prepareAnalysisRequest(userId, monthId, currentBudget);
      return await _getAIRecommendations(request);
    } catch (e, stackTrace) {
      debugPrint(
          '❌ BudgetReallocationService: Failed to get recommendations: $e');
      final error = AppError.from(e, stackTrace);
      error.log();
      rethrow;
    }
  }

  /// Prepare analysis request with budget state, user profile, and recent expenses.
  Future<BudgetReallocationRequest> _prepareAnalysisRequest(
    String userId,
    String monthId,
    Budget currentBudget,
  ) async {
    debugPrint('📊 Preparing analysis request for $monthId');

    // 1. Fetch user behavior profile
    final userProfile =
        await _userBehaviorRepository.getUserBehaviorProfile(userId);
    if (userProfile == null) {
      throw ReallocationException(
        'User behavior profile not found for user $userId',
        code: 'PROFILE_NOT_FOUND',
      );
    }

    // 2. Fetch latest spending analysis
    final spendingAnalysis =
        await _analysisRepository.getLatestAnalysis(userId);
    if (spendingAnalysis == null) {
      debugPrint(
          '⚠️ No spending analysis found for user $userId. Using minimal context.');
    } else {
      debugPrint(
          '✅ Found spending analysis from ${spendingAnalysis.metadata['analysis_timestamp']}');
      debugPrint(
          '📊 Summary length: ${spendingAnalysis.summary.length} characters');
      debugPrint('📊 AI Model used: ${spendingAnalysis.metadata['ai_model']}');
    }

    // 3. Fetch active financial goals
    final activeGoals = await _goalsRepository.getActiveGoals();
    debugPrint('🎯 Found ${activeGoals.length} active financial goals');

    // 4. Fetch historical expenses for the last 10 days
    final allExpenses = await _expensesRepository.getExpenses();
    final monthParts = monthId.split('-');
    final fromDate = DateTime(int.parse(monthParts[0]), int.parse(monthParts[1]));
    final nextMonth = DateTime(fromDate.year, fromDate.month + 1);
    final now = DateTime.now();
    final toDate = now.isBefore(nextMonth) ? now : nextMonth;
    final recentExpenses = allExpenses
        .where((e) => !e.date.isBefore(fromDate) && e.date.isBefore(toDate))
        .toList();

    debugPrint(
        '💰 Found ${recentExpenses.length} expenses for selected month');
    if (recentExpenses.isNotEmpty) {
      final totalAmount = recentExpenses.fold(0.0, (sum, e) => sum + e.amount);
      debugPrint(
          '💰 Total recent spending: ${totalAmount.toStringAsFixed(2)} ${currentBudget.currency}');
    }

    // 5. Create the request model
    final request = BudgetReallocationRequest(
      userProfile: ReallocationUserProfileData.fromProfile(userProfile),
      currentBudget: ReallocationBudgetData.fromBudget(currentBudget),
      recentExpenses: recentExpenses
          .map((e) => ReallocationExpenseData.fromExpense(e))
          .toList(),
      goals: activeGoals.map((g) => ReallocationGoalData.fromGoal(g)).toList(),
      spendingAnalysis:
          spendingAnalysis ?? _createEmptySpendingAnalysis(userId),
    );

    debugPrint('📊 Request prepared with:');
    debugPrint('  - User profile: ${userProfile.userId}');
    debugPrint(
        '  - Budget total: ${currentBudget.total} ${currentBudget.currency}');
    debugPrint('  - Recent expenses: ${recentExpenses.length}');
    debugPrint('  - Goals: ${activeGoals.length}');
    debugPrint('  - Analysis available: ${spendingAnalysis != null}');

    return request;
  }

  /// Create a minimal spending analysis object when none is available
  SpendingBehaviorAnalysisResult _createEmptySpendingAnalysis(String userId) {
    debugPrint('🔄 Creating empty spending analysis for user $userId');

    // Create a minimal metadata map directly
    final metadataMap = {
      'analysis_timestamp': DateTime.now().toIso8601String(),
      'ai_model': 'placeholder',
      'version': '1.0.0',
      'user_id': userId,
      'analysis_type': 'empty_placeholder',
    };

    try {
      // Create minimal simplified analysis
      final result = SpendingBehaviorAnalysisResult(
        categoryInsights: [], // Empty category insights
        keyInsights: ['No previous analysis available'],
        actionableRecommendations: [
          'Complete spending behavior analysis first'
        ],
        summary:
            'No previous spending behavior analysis available for this user.',
        metadata: metadataMap,
      );

      debugPrint('🔄 Empty analysis created successfully');
      return result;
    } catch (e) {
      debugPrint('❌ Failed to create empty analysis: $e');
      // Fallback - this should not happen but provides safety
      throw ReallocationException(
        'Failed to create placeholder spending analysis: $e',
        code: 'PLACEHOLDER_CREATION_FAILED',
        originalError: e,
      );
    }
  }

  /// Get AI recommendations using the backend API.
  Future<BudgetReallocationResponse> _getAIRecommendations(
    BudgetReallocationRequest request,
  ) async {
    debugPrint('🤖 Getting AI recommendations from API backend');

    try {
      await _apiClient.initialize();

      debugPrint('🤖 Sending request to budget reallocation API...');
      debugPrint('🤖 Request contains:');
      debugPrint(
          '  - Analysis summary: ${request.spendingAnalysis.summary.length} chars');
      debugPrint(
          '  - Budget categories: ${request.currentBudget.categories.length}');
      debugPrint('  - Recent expenses: ${request.recentExpenses.length}');
      debugPrint('  - Goals: ${request.goals.length}');

      final response = await _apiClient.analyzeBudgetReallocation(
        request: request,
      );

      debugPrint('🤖 API response received');
      debugPrint('🤖 Response keys: ${response.keys.toList()}');

      final result = BudgetReallocationResponse.fromJson(response);

      debugPrint(
          '🤖 Parsed ${result.suggestions.length} reallocation suggestions');
      if (result.metadata != null) {
        debugPrint('🤖 Analysis ID: ${result.metadata!.analysisId}');
        debugPrint('🤖 Model version: ${result.metadata!.modelVersion}');
      }

      // Log suggestions summary
      if (result.suggestions.isNotEmpty) {
        final totalReallocation =
            result.suggestions.fold(0.0, (sum, s) => sum + s.amount);
        debugPrint(
            '🤖 Total suggested reallocation: ${totalReallocation.toStringAsFixed(2)}');

        for (final suggestion in result.suggestions) {
          debugPrint(
              '🤖 ${suggestion.fromCategory} → ${suggestion.toCategory}: ${suggestion.amount} (${suggestion.criticality})');
        }
      }

      return result;
    } catch (e) {
      debugPrint('❌ Failed to get AI recommendations: $e');
      throw ReallocationException(
        'AI analysis failed: $e',
        code: 'AI_ANALYSIS_FAILED',
        originalError: e,
      );
    }
  }

  /// Apply AI recommendations to create an optimized budget.
  Future<Budget> _applyRecommendations(
    Budget currentBudget,
    BudgetReallocationResponse response,
    String monthId,
  ) async {
    if (response.suggestions.isEmpty) return currentBudget;
    return _reallocateBudgetUseCase.execute(monthId, response.suggestions);
  }

  /// Calculate category utilization rates  /// Calculate category utilization rates
  // ignore: unused_element
  Map<String, double> _calculateCategoryUtilization(
    Budget budget,
    List<Expense> monthExpenses,
  ) {
    final utilization = <String, double>{};

    for (final entry in budget.categories.entries) {
      final categoryId = entry.key;
      final categoryBudget = entry.value;

      if (categoryBudget.budget <= 0) {
        utilization[categoryId] = 0.0;
        continue;
      }

      final categoryExpenses = monthExpenses
          .where((expense) => expense.category.id == categoryId)
          .fold(0.0, (sum, expense) => sum + expense.amount);

      utilization[categoryId] =
          (categoryExpenses / categoryBudget.budget).clamp(0.0, 2.0);
    }

    return utilization;
  }

  /// Validate month ID format
  bool _isValidMonthId(String monthId) {
    final regex = RegExp(r'^\d{4}-\d{2}$');
    if (!regex.hasMatch(monthId)) return false;

    final parts = monthId.split('-');
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);

    return year != null &&
        month != null &&
        year >= 2020 &&
        year <= 2100 &&
        month >= 1 &&
        month <= 12;
  }

  /// Get category name from ID for display purposes
  String getCategoryName(String categoryId) {
    try {
      final category = entities.CategoryExtension.fromId(categoryId);
      return category?.id ?? categoryId;
    } catch (e) {
      return categoryId;
    }
  }
}

/// Exception thrown when budget reallocation fails
class ReallocationException extends AppError {
  ReallocationException(
    super.message, {
    String? code,
    super.originalError,
    super.stackTrace,
  }) : super(
          code: code ?? 'REALLOCATION_ERROR',
        );
}
