import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diini_app/theme/app_theme.dart';
import 'package:diini_app/widgets/common_widgets.dart';

void main() {
  test('Light and Dark themes use JABRA Islamic green, cream, and gold palette', () {
    final light = buildTheme(Brightness.light);
    final dark = buildTheme(Brightness.dark);

    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, cream);
    expect(light.colorScheme.secondary, gold);

    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor, bgDark);
    expect(dark.colorScheme.secondary, gold);
  });

  testWidgets('JabraLogo, AppCard, buttons, and status badge render cleanly',
      (WidgetTester tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: ListView(
            padding: AppSpacing.pagePadding,
            children: [
              const JabraLogo(),
              const SizedBox(height: 12),
              AppCard(
                onTap: () => tapped = true,
                child: const Text('Test Card'),
              ),
              const SizedBox(height: 12),
              JabraPrimaryButton(
                label: 'Continue',
                onPressed: () => tapped = true,
              ),
              const SizedBox(height: 8),
              const JabraSecondaryButton(label: 'Secondary'),
              const SizedBox(height: 8),
              const JabraStatusBadge(label: 'Offline Ready'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('JABRA'), findsOneWidget);
    expect(find.text('Test Card'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Secondary'), findsOneWidget);
    expect(find.text('Offline Ready'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    expect(tapped, isTrue);
  });
}
