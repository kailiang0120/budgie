import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// Shared modern fintech input field component with crisp borders and tabular numeric support.
class CustomTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final String labelText;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? prefixText;
  final IconData? prefixIcon;
  final String? suffixText;
  final IconData? suffixIcon;
  final Widget? suffixIconWidget;
  final Function(String)? onChanged;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool isRequired;
  final bool isPassword;
  final bool isMultiline;
  final int? maxLines;
  final int? minLines;
  final double borderRadius;
  final bool enabled;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;
  final Function(String)? onFieldSubmitted;
  final bool autocorrect;
  final bool enableSuggestions;

  const CustomTextField({
    super.key,
    this.controller,
    this.initialValue,
    required this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixText,
    this.prefixIcon,
    this.suffixText,
    this.suffixIcon,
    this.suffixIconWidget,
    this.onChanged,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.isRequired = false,
    this.isPassword = false,
    this.isMultiline = false,
    this.maxLines,
    this.minLines,
    this.borderRadius = AppConstants.borderRadiusMedium,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
    this.onEditingComplete,
    this.onFieldSubmitted,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();

  /// Numeric input factory.
  factory CustomTextField.number({
    TextEditingController? controller,
    String? initialValue,
    required String labelText,
    String? hintText,
    String? helperText,
    String? errorText,
    String? prefixText,
    IconData? prefixIcon,
    String? suffixText,
    Function(String)? onChanged,
    String? Function(String?)? validator,
    bool isRequired = false,
    bool allowDecimal = true,
    bool allowZero = false,
    int? maxLength,
    double? borderRadius,
    bool enabled = true,
  }) {
    return CustomTextField(
      controller: controller,
      initialValue: initialValue,
      labelText: labelText,
      hintText: hintText,
      helperText: helperText,
      errorText: errorText,
      prefixText: prefixText,
      prefixIcon: prefixIcon ?? Icons.attach_money,
      suffixText: suffixText,
      onChanged: onChanged,
      validator: validator ??
          (value) {
            if (isRequired && (value == null || value.isEmpty)) {
              return AppConstants.requiredFieldMessage;
            }
            if (value != null && value.isNotEmpty) {
              if (double.tryParse(value) == null) {
                return AppConstants.invalidNumberMessage;
              }
              if (!allowZero && double.parse(value) <= 0) {
                return AppConstants.positiveNumberMessage;
              }
              if (allowZero && double.parse(value) < 0) {
                return 'Value cannot be negative';
              }
            }
            return null;
          },
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        if (allowDecimal)
          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
        if (!allowDecimal) FilteringTextInputFormatter.digitsOnly,
      ],
      isRequired: isRequired,
      borderRadius: borderRadius ?? AppConstants.borderRadiusMedium,
      enabled: enabled,
    );
  }

  /// Currency input factory.
  factory CustomTextField.currency({
    TextEditingController? controller,
    String? initialValue,
    required String labelText,
    String? hintText,
    String? helperText,
    String? errorText,
    String currencySymbol = 'MYR',
    Function(String)? onChanged,
    String? Function(String?)? validator,
    bool isRequired = false,
    bool allowZero = false,
    double borderRadius = AppConstants.borderRadiusMedium,
    bool enabled = true,
  }) {
    return CustomTextField.number(
      controller: controller,
      initialValue: initialValue,
      labelText: labelText,
      hintText: hintText,
      helperText: helperText,
      errorText: errorText,
      prefixIcon: Icons.attach_money,
      suffixText: currencySymbol,
      onChanged: onChanged,
      validator: validator ??
          (value) {
            if (isRequired && (value == null || value.isEmpty)) {
              return AppConstants.requiredFieldMessage;
            }
            if (value != null && value.isNotEmpty) {
              if (double.tryParse(value) == null) {
                return AppConstants.invalidNumberMessage;
              }
              if (!allowZero && double.parse(value) <= 0) {
                return AppConstants.positiveNumberMessage;
              }
              if (allowZero && double.parse(value) < 0) {
                return 'Value cannot be negative';
              }
            }
            return null;
          },
      isRequired: isRequired,
      allowDecimal: true,
      borderRadius: borderRadius,
      enabled: enabled,
    );
  }
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _obscureText = true;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  void _togglePasswordVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  Widget? _buildSuffixIcon() {
    if (widget.suffixIconWidget != null) {
      return widget.suffixIconWidget;
    }

    if (widget.isPassword) {
      return IconButton(
        icon: Icon(
          _obscureText ? Icons.visibility : Icons.visibility_off,
          size: AppConstants.iconSizeMedium.sp,
        ),
        onPressed: _togglePasswordVisibility,
        splashRadius: AppConstants.iconSizeMedium.r,
      );
    }

    if (widget.suffixIcon != null) {
      return Icon(widget.suffixIcon, size: AppConstants.iconSizeMedium.sp);
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final effectiveMaxLines =
        widget.isMultiline ? (widget.maxLines ?? 5) : (widget.maxLines ?? 1);
    final effectiveMinLines =
        widget.isMultiline ? (widget.minLines ?? 3) : (widget.minLines ?? 1);
    final isNumeric = widget.keyboardType == TextInputType.number ||
        widget.keyboardType.index == TextInputType.number.index;

    return TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      decoration: InputDecoration(
        labelText:
            widget.isRequired ? '${widget.labelText} *' : widget.labelText,
        hintText: widget.hintText,
        helperText: widget.helperText,
        errorText: widget.errorText,
        prefixText: widget.prefixText,
        prefixStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
          color: appColors.textSecondary,
        ),
        prefixIcon: widget.prefixIcon != null
            ? Icon(
                widget.prefixIcon,
                size: 18.sp,
                color: appColors.textSecondary,
              )
            : null,
        suffixText: widget.suffixText,
        suffixStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
          color: appColors.textSecondary,
        ),
        suffixIcon: _buildSuffixIcon(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          borderSide: BorderSide(
            color: appColors.borderSubtle,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          borderSide: BorderSide(
            color: colorScheme.error,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          borderSide: BorderSide(
            color: colorScheme.error,
            width: 1.5,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          borderSide: BorderSide(
            color: appColors.borderSubtle.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        filled: true,
        fillColor: widget.enabled ? theme.cardColor : appColors.disabledFill,
        labelStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          color: widget.enabled ? appColors.textSecondary : appColors.textMuted,
          fontSize: 13.5.sp,
        ),
        hintStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          color: appColors.textMuted
              .withValues(alpha: widget.enabled ? 0.85 : 0.5),
          fontSize: 13.5.sp,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppConstants.spacingLarge.w,
          vertical: 14.h,
        ),
      ),
      keyboardType:
          widget.isMultiline ? TextInputType.multiline : widget.keyboardType,
      obscureText: widget.isPassword ? _obscureText : false,
      maxLines: effectiveMaxLines,
      minLines: effectiveMinLines,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      validator: widget.validator ??
          (widget.isRequired
              ? (value) => (value == null || value.isEmpty)
                  ? AppConstants.requiredFieldMessage
                  : null
              : null),
      style: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 15.sp,
        fontWeight: isNumeric ? FontWeight.w600 : FontWeight.w400,
        fontFeatures: isNumeric ? AppTheme.tabularFigures : null,
        color: widget.enabled ? colorScheme.onSurface : appColors.textMuted,
      ),
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      textInputAction: widget.textInputAction,
      onEditingComplete: widget.onEditingComplete,
      onFieldSubmitted: widget.onFieldSubmitted,
      autocorrect: widget.isPassword ? false : widget.autocorrect,
      enableSuggestions: widget.isPassword ? false : widget.enableSuggestions,
    );
  }
}
