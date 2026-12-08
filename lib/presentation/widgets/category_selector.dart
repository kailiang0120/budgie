import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/category.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/category_manager.dart';

/// Category selector chip with a clean bottom-sheet grid picker.
class CategorySelector extends StatelessWidget {
  final Category selectedCategory;
  final Function(Category) onCategorySelected;
  final double containerSize;
  final double iconSize;
  final double fontSize;
  final bool showCategoryName;
  final List<Category>? categories;

  const CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    this.containerSize = 72,
    this.iconSize = 32,
    this.fontSize = 14,
    this.showCategoryName = true,
    this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final categoryColor = CategoryManager.getColor(selectedCategory);
    final categoryIcon = CategoryManager.getIcon(selectedCategory);
    final categoryName = CategoryManager.getName(selectedCategory);
    final radius = BorderRadius.circular(20.r);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showCategoryPicker(context),
        borderRadius: radius,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: containerSize.r,
                height: containerSize.r,
                decoration: BoxDecoration(
                  color: categoryColor.withValues(alpha: 0.12),
                  borderRadius: radius,
                  border: Border.all(
                    color: categoryColor.withValues(alpha: 0.30),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Icon(
                    categoryIcon,
                    size: iconSize.sp,
                    color: categoryColor,
                  ),
                ),
              ),
              if (showCategoryName) ...[
                SizedBox(height: 8.h),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      categoryName,
                      style: TextStyle(
                        color: categoryColor,
                        fontSize: fontSize.sp,
                        fontFamily: AppTheme.fontFamily,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16.sp,
                      color: context.appColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCategoryPicker(BuildContext context) {
    final availableCategories = categories ?? CategoryManager.allCategories;

    showModalBottomSheet(
      context: context,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final appColors = context.appColors;

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppConstants.spacingLarge.w,
              0,
              AppConstants.spacingLarge.w,
              AppConstants.spacingLarge.h,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Category',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 14.h),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10.h,
                    crossAxisSpacing: 10.w,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: availableCategories.length,
                  itemBuilder: (context, index) {
                    final category = availableCategories[index];
                    final isSelected = category == selectedCategory;
                    final categoryColor = CategoryManager.getColor(category);
                    final categoryIcon = CategoryManager.getIcon(category);
                    final categoryName = CategoryManager.getName(category);

                    return Material(
                      color: isSelected
                          ? categoryColor.withValues(alpha: 0.14)
                          : categoryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14.r),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14.r),
                        onTap: () {
                          onCategorySelected(category);
                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: isSelected
                                  ? categoryColor
                                  : appColors.borderSubtle,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                categoryIcon,
                                color: categoryColor,
                                size: 24.sp,
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                categoryName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12.sp,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
