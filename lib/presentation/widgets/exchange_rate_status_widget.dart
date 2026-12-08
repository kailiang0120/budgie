import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../data/infrastructure/services/currency_conversion_service.dart';
import '../../di/injection_container.dart' as di;
import '../utils/app_theme.dart';
import '../utils/snackbar_utils.dart';

/// Compact status pill displaying BNM exchange rate freshness and refresh trigger when needed.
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
    final showRefresh = _isStale || _lastUpdateTime == null;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12.w,
        vertical: 8.h,
      ),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.10),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.24),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getStatusIcon(),
            size: 16.sp,
            color: statusColor,
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              _getStatusText(),
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12.5.sp,
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showRefresh) ...[
            SizedBox(width: 8.w),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isLoading ? null : _refreshRates,
                borderRadius: BorderRadius.circular(8.r),
                child: Padding(
                  padding: EdgeInsets.all(6.r),
                  child: _isLoading
                      ? SizedBox(
                          width: 15.r,
                          height: 15.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(statusColor),
                          ),
                        )
                      : Icon(
                          Icons.refresh,
                          size: 17.sp,
                          color: statusColor,
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
