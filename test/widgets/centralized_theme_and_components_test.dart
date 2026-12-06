import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgie/presentation/utils/app_theme.dart';
import 'package:budgie/presentation/utils/dialog_utils.dart';
import 'package:budgie/presentation/utils/snackbar_utils.dart';
import 'package:budgie/presentation/widgets/app_progress_bar.dart';
import 'package:budgie/presentation/widgets/custom_card.dart';
import 'package:budgie/presentation/widgets/state_placeholder.dart';
import 'package:budgie/presentation/widgets/status_badge.dart';
import 'package:budgie/presentation/widgets/submit_button.dart';

Widget _wrapWithApp({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ScreenUtilInit(
    designSize: const Size(430, 952),
    minTextAdapt: true,
    builder: (context, _) => MaterialApp(
      theme: AppTheme.getLightTheme(context),
      darkTheme: AppTheme.getDarkTheme(context),
      themeMode: themeMode,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('Centralized theme and shared UI components', () {
    testWidgets('AppTheme light & dark modes expose distinct AppColorTokens',
        (tester) async {
      late AppColorTokens lightTokens;
      late AppColorTokens darkTokens;

      await tester.pumpWidget(_wrapWithApp(
        themeMode: ThemeMode.light,
        child: Builder(builder: (context) {
          lightTokens = context.appColors;
          return const SizedBox();
        }),
      ));
      expect(lightTokens.success, AppColorTokens.light.success);
      expect(lightTokens.navBarBackground, AppColorTokens.light.navBarBackground);

      await tester.pumpWidget(_wrapWithApp(
        themeMode: ThemeMode.dark,
        child: Builder(builder: (context) {
          darkTokens = context.appColors;
          return const SizedBox();
        }),
      ));
      await tester.pumpAndSettle();
      expect(darkTokens.success, AppColorTokens.dark.success);
      expect(darkTokens.navBarBackground, AppColorTokens.dark.navBarBackground);
      expect(lightTokens.navBarBackground, isNot(darkTokens.navBarBackground));
    });

    testWidgets(
        'renders CustomCard, SubmitButton, AppProgressBar, StatusBadge, EmptyStateWidget, ErrorStateWidget',
        (tester) async {
      var submitCount = 0;
      var outlinedCount = 0;
      var emptyActionCount = 0;
      var errorRetryCount = 0;
      var errorSecondaryCount = 0;

      await tester.pumpWidget(_wrapWithApp(
        child: SingleChildScrollView(
          child: Column(
            children: [
              CustomCard.withTitle(
                title: 'Monthly Summary',
                icon: Icons.analytics,
                trailing: const Text('Trail'),
                child: const Text('Inner content'),
              ),
              SubmitButton(
                text: 'Save',
                isLoading: false,
                onPressed: () => submitCount++,
              ),
              SubmitButton(
                text: 'SavingNow',
                loadingText: 'Working...',
                isLoading: true,
                onPressed: () => submitCount++,
              ),
              SubmitButton.outlined(
                text: 'Cancel',
                onPressed: () => outlinedCount++,
              ),
              const AppProgressBar(value: double.nan),
              const AppProgressBar(
                value: 1.5,
                gradient: LinearGradient(colors: [Colors.green, Colors.blue]),
              ),
              const StatusBadge(
                label: 'On Track',
                color: Colors.green,
                compact: true,
              ),
              EmptyStateWidget(
                icon: Icons.inbox,
                title: 'Nothing here',
                subtitle: 'Add your first item',
                actionLabel: 'Add Item',
                onAction: () => emptyActionCount++,
              ),
              ErrorStateWidget(
                title: 'Load Failed',
                message: 'Please retry',
                actionLabel: 'Retry',
                onAction: () => errorRetryCount++,
                secondaryActionLabel: 'Go Back',
                onSecondaryAction: () => errorSecondaryCount++,
              ),
            ],
          ),
        ),
      ));

      expect(find.text('Monthly Summary'), findsOneWidget);
      expect(find.text('Trail'), findsOneWidget);
      expect(find.text('Inner content'), findsOneWidget);
      expect(find.text('Working...'), findsOneWidget);
      expect(find.text('On Track'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.tap(find.text('Working...')); // isLoading disables tap
      await tester.tap(find.text('Cancel'));
      await tester.ensureVisible(find.text('Add Item'));
      await tester.tap(find.text('Add Item'));
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.ensureVisible(find.text('Go Back'));
      await tester.tap(find.text('Go Back'));
      await tester.pump();

      expect(submitCount, 1);
      expect(outlinedCount, 1);
      expect(emptyActionCount, 1);
      expect(errorRetryCount, 1);
      expect(errorSecondaryCount, 1);
    });

    testWidgets('SnackbarUtils & DialogUtils render and return expected results',
        (tester) async {
      bool? confirmResult;
      bool? deleteResult;

      await tester.pumpWidget(_wrapWithApp(
        child: Builder(
          builder: (context) => Column(
            children: [
              ElevatedButton(
                onPressed: () => SnackbarUtils.showSuccess(context, 'Saved ok'),
                child: const Text('ShowSuccess'),
              ),
              ElevatedButton(
                onPressed: () => SnackbarUtils.showError(context, 'Boom'),
                child: const Text('ShowError'),
              ),
              ElevatedButton(
                onPressed: () async {
                  confirmResult = await DialogUtils.showConfirmationDialog(
                    context,
                    title: 'Confirm Action',
                    content: 'Proceed?',
                    confirmText: 'Yes',
                    cancelText: 'No',
                  );
                },
                child: const Text('OpenConfirm'),
              ),
              ElevatedButton(
                onPressed: () async {
                  deleteResult = await DialogUtils.showDeleteConfirmation(
                    context,
                    title: 'Delete Item',
                    content: 'Delete forever?',
                  );
                },
                child: const Text('OpenDelete'),
              ),
            ],
          ),
        ),
      ));

      await tester.tap(find.text('ShowSuccess'));
      await tester.pump();
      expect(find.text('Saved ok'), findsOneWidget);

      await tester.tap(find.text('ShowError'));
      await tester.pump();
      expect(find.text('Boom'), findsOneWidget);

      await tester.tap(find.text('OpenConfirm'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Action'), findsOneWidget);
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(confirmResult, isTrue);

      await tester.tap(find.text('OpenDelete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(deleteResult, isFalse);
    });
  });
}
