import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/theme/app_colors.dart';
import '../lib/core/widgets/app_snack_bar.dart';

void main() {
  testWidgets('shows a consistent success snackbar that can be dismissed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () {
                  AppSnackBar.show(
                    context,
                    AppSnackBar.create(content: const Text('Changes saved')),
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();

    final snackBar = AppSnackBar.create(content: const Text('Changes saved'));
    expect(snackBar.behavior, SnackBarBehavior.floating);
    expect(snackBar.backgroundColor, AppColors.primary);
    expect(find.text('Changes saved'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.check_rounded)).color,
      Colors.white,
    );
    expect(find.byTooltip('Tutup notifikasi'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Changes saved'), findsNothing);
  });

  testWidgets('uses an error indicator for error snackbars', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () {
                  AppSnackBar.show(
                    context,
                    AppSnackBar.create(
                      content: const Text('Could not save'),
                      tone: AppSnackBarTone.error,
                    ),
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();

    final snackBar = AppSnackBar.create(
      content: const Text('Could not save'),
      tone: AppSnackBarTone.error,
    );
    expect(snackBar.backgroundColor, AppColors.danger);
    expect(find.text('Could not save'), findsOneWidget);
    final closeIcons = tester.widgetList<Icon>(
      find.byIcon(Icons.close_rounded),
    );
    expect(closeIcons.length, 2);
    expect(closeIcons.first.color, Colors.white);
    expect(find.byTooltip('Tutup notifikasi'), findsOneWidget);
  });

  testWidgets('shows above an open modal bottom sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (sheetContext) => SizedBox(
                  height: 300,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Open sheet'),
                        TextButton(
                          onPressed: () {
                            AppSnackBar.show(
                              sheetContext,
                              AppSnackBar.create(
                                content: const Text('Failure above sheet'),
                                tone: AppSnackBarTone.error,
                              ),
                            );
                          },
                          child: const Text('Show error'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show error'));
    await tester.pumpAndSettle();

    expect(find.text('Open sheet'), findsOneWidget);
    expect(find.text('Failure above sheet'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Failure above sheet')).dy,
      lessThan(tester.getTopLeft(find.text('Open sheet')).dy),
    );
  });
}
