import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../data/infrastructure/services/currency_conversion_service.dart';
import '../../di/injection_container.dart' as di;
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/snackbar_utils.dart';

/// Widget to display exchange rate status and allow manual refresh.
class ExchangeRateStatusWidget extends StatefulWidget {
  const ExchangeRateStatusWidget({super.key});

  @override
  State<ExchangeRateStatusWidget> createState() =>
      _ExchangeRateStatusWidgetState();
}

class _ExchangeRateStatusWidgetState extends State<ExchangeRateStatusWidget> {
  DateTime? _lastUpdateTime;
  bool _isLoading = false;
  bool _isStale = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    try {
      final currencyService = di.sl<CurrencyConversionService>();
      final lastUpdate = await currencyService.getLastUpdateTime();
      final isStale = await currencyService.areRatesStale();

      if (mounted) {
        setState(() {
          _lastUpdateTime = lastUpdate;
          _isStale = isStale;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('exchange_rate_status_widget: Diagnostic output redacted');
      }
    }
  }

  Future<void> _refreshRates() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final currencyService = di.sl<CurrencyConversionService>();
      final success = await currencyService.refreshRates(
        context: context,
        onStatus: (message,
            {isError = false, isLoading = false, isSuccess = false}) {
          if (!mounted || message.isEmpty) return;
          if (isError) {
            SnackbarUtils.showError(context, message);
          } else if (isSuccess) {
            SnackbarUtils.showSuccess(context, message);
          } else if (isLoading) {
            SnackbarUtils.showInfo(
              context,
              message,
              duration: const Duration(seconds: 2),
            );
          } else {
            SnackbarUtils.showNeutral(context, message);
          }
        },
      );
      if (success) {
        await _checkStatus();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('exchange_rate_status_widget: Diagnostic output redacted');
      }
      if (!mounted) return;
      SnackbarUtils.showError(context, 'Failed to refresh exchange rates');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getStatusText() {
    if (_lastUpdateTime == null) {
      return 'Exchange rates not loaded';
    }

    final now = DateTime.now();
    final difference = now.difference(_lastUpdateTime!);

    if (difference.inDays > 0) {
      return 'Updated ${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return 'Updated ${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return 'Updated ${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Updated just now';
    }
  }

  Color _getStatusColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    if (_lastUpdateTime == null) {
      return colorScheme.error;
    }
    if (_isStale) {
      return appColors.warning;
    }
    return appColors.success;
  }

  IconData _getStatusIcon() {
    if (_lastUpdateTime == null) {
      return Icons.error_outline;
    }
    if (_isStale) {
      return Icons.schedule;
    }
    return Icons.check_circle_outline;
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(context);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMedium.w,
        vertical: AppConstants.spacingSmall.h,
      ),
      decoration: BoxDecoration(
        color:
            statusColor.withAlpha((255 * AppConstants.opacityOverlay).toInt()),
        border: Border.all(
          color: statusColor.withAlpha((255 * AppConstants.opacityLow).toInt()),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusSmall.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getStatusIcon(),
            size: AppConstants.iconSizeSmall.sp,
            color: statusColor,
          ),
          SizedBox(width: AppConstants.spacingXSmall.w),
          Flexible(
            child: Text(
              _getStatusText(),
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: AppConstants.textSizeSmall.sp,
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_isStale || _lastUpdateTime == null) ...[
            SizedBox(width: AppConstants.spacingSmall.w),
            GestureDetector(
              onTap: _isLoading ? null : _refreshRates,
              child: _isLoading
                  ? SizedBox(
                      width: AppConstants.iconSizeSmall.w,
                      height: AppConstants.iconSizeSmall.h,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    )
                  : Icon(
                      Icons.refresh,
                      size: AppConstants.iconSizeSmall.sp,
                      color: statusColor,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
