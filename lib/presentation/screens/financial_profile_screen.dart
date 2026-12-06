import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/user_behavior_profile.dart';
import '../../domain/repositories/user_behavior_repository.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/snackbar_utils.dart';
import '../widgets/app_progress_bar.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_dropdown_field.dart';
import '../widgets/submit_button.dart';

class FinancialProfileScreen extends StatefulWidget {
  final UserBehaviorProfile? existingProfile;
  final UserBehaviorRepository userBehaviorRepository;

  const FinancialProfileScreen({
    super.key,
    this.existingProfile,
    required this.userBehaviorRepository,
  });

  @override
  State<FinancialProfileScreen> createState() => _FinancialProfileScreenState();
}

class _FinancialProfileScreenState extends State<FinancialProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pageController = PageController();
  bool _isSubmitting = false;
  int _currentStep = 0;
  final int _totalSteps = 3;

  IncomeStability _selectedIncomeStability = IncomeStability.stable;
  SpendingMentality _selectedSpendingMentality = SpendingMentality.balanced;
  RiskAppetite _selectedRiskAppetite = RiskAppetite.medium;
  FinancialLiteracyLevel _selectedFinancialLiteracy =
      FinancialLiteracyLevel.intermediate;

  FinancialPriority _selectedFinancialPriority = FinancialPriority.saving;
  SavingHabit _selectedSavingHabit = SavingHabit.regular;
  FinancialStressLevel _selectedFinancialStressLevel =
      FinancialStressLevel.moderate;
  Occupation _selectedOccupation = Occupation.employed;

  bool _dataConsentAccepted = false;

  @override
  void initState() {
    super.initState();
    _initializeFromExistingProfile();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _initializeFromExistingProfile() {
    if (widget.existingProfile != null) {
      final profile = widget.existingProfile!;
      setState(() {
        _selectedIncomeStability = profile.incomeStability;
        _selectedSpendingMentality = profile.spendingMentality;
        _selectedRiskAppetite = profile.riskAppetite;
        _selectedFinancialLiteracy = profile.financialLiteracyLevel;
        _selectedFinancialPriority = profile.financialPriority;
        _selectedSavingHabit = profile.savingHabit;
        _selectedFinancialStressLevel = profile.financialStressLevel;
        _selectedOccupation = profile.occupation;
        _dataConsentAccepted = profile.hasDataConsent;
      });
    }
  }

  void _nextStep() {
    if (_currentStep == _totalSteps - 1 && !_dataConsentAccepted) {
      SnackbarUtils.showError(
        context,
        'Please accept the data usage policy to continue.',
        floating: false,
      );
      return;
    }

    if (_currentStep < _totalSteps - 1) {
      setState(() {
        _currentStep++;
      });
      _pageController.nextPage(
        duration: AppConstants.animationDurationMedium,
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: AppConstants.animationDurationMedium,
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_dataConsentAccepted) {
      SnackbarUtils.showError(
        context,
        'Please accept the data usage policy to save your profile.',
        floating: false,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await widget.userBehaviorRepository
          .cleanupDuplicateProfiles('guest_user');

      final profile = UserBehaviorProfile(
        id: widget.existingProfile?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        userId: 'guest_user',
        incomeStability: _selectedIncomeStability,
        spendingMentality: _selectedSpendingMentality,
        riskAppetite: _selectedRiskAppetite,
        financialLiteracyLevel: _selectedFinancialLiteracy,
        financialPriority: _selectedFinancialPriority,
        savingHabit: _selectedSavingHabit,
        financialStressLevel: _selectedFinancialStressLevel,
        occupation: _selectedOccupation,
        createdAt: widget.existingProfile?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        dataConsentAcceptedAt: _dataConsentAccepted ? DateTime.now() : null,
        isComplete: true,
      );

      await widget.userBehaviorRepository.saveUserBehaviorProfile(profile);

      if (mounted) {
        SnackbarUtils.showSuccess(
          context,
          'Financial profile saved successfully!',
          floating: false,
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Error saving profile: $e',
          floating: false,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Your Financial Profile',
          style: TextStyle(
            fontSize: AppConstants.textSizeXLarge.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(60.h),
          child: Column(
            children: [
              Padding(
                padding: AppConstants.screenPaddingHorizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Step ${_currentStep + 1} of $_totalSteps',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeSmall.sp,
                        color: appColors.textSecondary,
                      ),
                    ),
                    Text(
                      '${((_currentStep + 1) / _totalSteps * 100).round()}% Complete',
                      style: TextStyle(
                        fontSize: AppConstants.textSizeSmall.sp,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppConstants.spacingMedium.h),
              Padding(
                padding: AppConstants.screenPaddingHorizontal,
                child: AppProgressBar(
                  value: (_currentStep + 1) / _totalSteps,
                  color: colorScheme.primary,
                  height: 4.0,
                ),
              ),
              SizedBox(height: AppConstants.spacingMedium.h),
            ],
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildIncomeAndRiskStep(),
            _buildBehaviorStep(),
            _buildFinancialLiteracyStep(),
          ],
        ),
      ),
      bottomNavigationBar: _buildNavigationButtons(),
    );
  }

  Widget _buildProfileQuestionCard<T>({
    required String title,
    required IconData icon,
    Color? accentColor,
    required T value,
    required List<T> items,
    required String labelText,
    required String description,
    required ValueChanged<T> onChanged,
    required String Function(T) itemLabelBuilder,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final effectiveAccent = accentColor ?? colorScheme.primary;

    return CustomCard.withTitle(
      title: title,
      icon: icon,
      iconColor: effectiveAccent,
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          CustomDropdownField<T>(
            value: value,
            items: items,
            labelText: labelText,
            onChanged: (selected) {
              if (selected != null) {
                onChanged(selected);
              }
            },
            itemLabelBuilder: itemLabelBuilder,
          ),
          SizedBox(height: AppConstants.spacingMedium.h),
          Container(
            width: double.infinity,
            padding: AppConstants.containerPaddingMedium,
            decoration: BoxDecoration(
              color: effectiveAccent
                  .withValues(alpha: AppConstants.opacityOverlay),
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusMedium.r),
            ),
            child: Text(
              description,
              style: TextStyle(
                fontSize: AppConstants.textSizeSmall.sp,
                color: appColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeAndRiskStep() {
    final appColors = context.appColors;

    return SingleChildScrollView(
      padding: AppConstants.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Income & Financial Profile',
            'Tell us about your income and financial situation',
            Icons.trending_up_rounded,
          ),
          SizedBox(height: AppConstants.spacingXLarge.h),
          _buildProfileQuestionCard<IncomeStability>(
            title: 'Income Stability',
            icon: Icons.work_rounded,
            value: _selectedIncomeStability,
            items: IncomeStability.values,
            labelText: 'How stable is your income?',
            description: _selectedIncomeStability.description,
            onChanged: (v) => setState(() => _selectedIncomeStability = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          _buildProfileQuestionCard<FinancialPriority>(
            title: 'Financial Priority',
            icon: Icons.priority_high_rounded,
            value: _selectedFinancialPriority,
            items: FinancialPriority.values,
            labelText: 'What is your current financial priority?',
            description: _selectedFinancialPriority.description,
            onChanged: (v) => setState(() => _selectedFinancialPriority = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          _buildProfileQuestionCard<SavingHabit>(
            title: 'Saving Habit',
            icon: Icons.savings_rounded,
            value: _selectedSavingHabit,
            items: SavingHabit.values,
            labelText: 'How often do you save?',
            description: _selectedSavingHabit.description,
            onChanged: (v) => setState(() => _selectedSavingHabit = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          _buildProfileQuestionCard<FinancialStressLevel>(
            title: 'Financial Stress Level',
            icon: Icons.sentiment_satisfied_alt_rounded,
            accentColor: appColors.warning,
            value: _selectedFinancialStressLevel,
            items: FinancialStressLevel.values,
            labelText: 'How stressed do you feel about your finances?',
            description: _selectedFinancialStressLevel.description,
            onChanged: (v) =>
                setState(() => _selectedFinancialStressLevel = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          _buildProfileQuestionCard<Occupation>(
            title: 'Occupation',
            icon: Icons.work_rounded,
            value: _selectedOccupation,
            items: Occupation.values,
            labelText: 'What is your current occupation?',
            description: _selectedOccupation.description,
            onChanged: (v) => setState(() => _selectedOccupation = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          _buildProfileQuestionCard<RiskAppetite>(
            title: 'Risk Appetite',
            icon: Icons.psychology_rounded,
            accentColor: appColors.warning,
            value: _selectedRiskAppetite,
            items: RiskAppetite.values,
            labelText: 'Your comfort level with financial risk',
            description: _selectedRiskAppetite.description,
            onChanged: (v) => setState(() => _selectedRiskAppetite = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
        ],
      ),
    );
  }

  Widget _buildBehaviorStep() {
    return SingleChildScrollView(
      padding: AppConstants.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Spending Behavior',
            'Tell us about your spending habits and mentality',
            Icons.shopping_cart_rounded,
          ),
          SizedBox(height: AppConstants.spacingXLarge.h),
          _buildProfileQuestionCard<SpendingMentality>(
            title: 'Spending Mentality',
            icon: Icons.psychology_rounded,
            value: _selectedSpendingMentality,
            items: SpendingMentality.values,
            labelText: 'How would you describe your spending style?',
            description: _selectedSpendingMentality.description,
            onChanged: (v) => setState(() => _selectedSpendingMentality = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialLiteracyStep() {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return SingleChildScrollView(
      padding: AppConstants.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Financial Literacy & Data Consent',
            'Help us personalize your experience and protect your privacy',
            Icons.psychology_rounded,
          ),
          SizedBox(height: AppConstants.spacingXLarge.h),
          _buildProfileQuestionCard<FinancialLiteracyLevel>(
            title: 'Financial Knowledge Level',
            icon: Icons.school_rounded,
            value: _selectedFinancialLiteracy,
            items: FinancialLiteracyLevel.values,
            labelText: 'How would you rate your financial knowledge?',
            description: _selectedFinancialLiteracy.description,
            onChanged: (v) => setState(() => _selectedFinancialLiteracy = v),
            itemLabelBuilder: (item) => item.displayName,
          ),
          SizedBox(height: AppConstants.spacingLarge.h),
          CustomCard.withTitle(
            title: 'Data Privacy & Consent',
            icon: Icons.privacy_tip_rounded,
            iconColor: appColors.warning,
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                Container(
                  padding: AppConstants.containerPaddingMedium,
                  decoration: BoxDecoration(
                    color: appColors.warning
                        .withValues(alpha: AppConstants.opacityOverlay),
                    borderRadius: BorderRadius.circular(
                        AppConstants.borderRadiusMedium.r),
                  ),
                  child: Text(
                    'We collect your financial data to provide personalized insights and recommendations. Your data is encrypted, never sold to third parties, and you can delete it anytime. By continuing, you consent to our data collection and usage practices.',
                    style: TextStyle(
                      fontSize: AppConstants.textSizeSmall.sp,
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
                SizedBox(height: AppConstants.spacingMedium.h),
                CheckboxListTile(
                  title: Text(
                    'I agree to the data usage policy and consent to data collection',
                    style: TextStyle(
                      fontSize: AppConstants.textSizeMedium.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  value: _dataConsentAccepted,
                  onChanged: (value) {
                    setState(() {
                      _dataConsentAccepted = value ?? false;
                    });
                  },
                  activeColor: colorScheme.primary,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(String title, String subtitle, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Row(
      children: [
        Container(
          padding: AppConstants.containerPaddingMedium,
          decoration: BoxDecoration(
            color:
                colorScheme.primary.withValues(alpha: AppConstants.opacityOverlay),
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusLarge.r),
          ),
          child: Icon(
            icon,
            color: colorScheme.primary,
            size: AppConstants.iconSizeLarge.sp,
          ),
        ),
        SizedBox(width: AppConstants.spacingMedium.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: AppConstants.textSizeXLarge.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: AppConstants.spacingXSmall.h),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: AppConstants.textSizeSmall.sp,
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationButtons() {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Container(
      padding: AppConstants.screenPadding,
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withValues(alpha: AppConstants.opacityOverlay),
            blurRadius: 10.r,
            offset: Offset(0, -5.h),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0) ...[
            Expanded(
              child: SubmitButton.outlined(
                text: 'Previous',
                onPressed: _previousStep,
              ),
            ),
            SizedBox(width: AppConstants.spacingMedium.w),
          ],
          Expanded(
            flex: _currentStep == 0 ? 1 : 2,
            child: SubmitButton(
              text: _currentStep == _totalSteps - 1 ? 'Save Profile' : 'Next',
              isLoading: _isSubmitting,
              onPressed:
                  _currentStep == _totalSteps - 1 ? _saveProfile : _nextStep,
              icon: _currentStep == _totalSteps - 1
                  ? Icons.save
                  : Icons.arrow_forward,
            ),
          ),
        ],
      ),
    );
  }
}
