import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/widgets/app_widgets.dart';

/// The shared form and layout widgets every screen is built from.
Widget _app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  group('AppPageLayout', () {
    testWidgets('shows the title, the child and a working back button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AppPageLayout(
                    title: 'الإعدادات',
                    child: Text('المحتوى'),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('الإعدادات'), findsOneWidget);
      expect(find.text('المحتوى'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('the back button can be left out', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const AppPageLayout(showBackButton: false, child: Text('x'))),
      );

      expect(find.byIcon(Icons.arrow_back), findsNothing);
    });

    testWidgets('the content is kept to the width it is given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const AppPageLayout(maxWidth: 200, child: Text('narrow')),
        ),
      );

      final double width = tester.getSize(find.text('narrow')).width;
      expect(width, lessThanOrEqualTo(200));
    });

    testWidgets('the brand can be shown above the page', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const AppPageLayout(showBrand: true, child: Text('x')),
        ),
      );

      expect(find.byType(AppBrand), findsOneWidget);
    });
  });

  group('AppBrand', () {
    testWidgets('draws the app mark', (WidgetTester tester) async {
      await tester.pumpWidget(_app(const Scaffold(body: AppBrand())));

      expect(find.byType(AppBrand), findsOneWidget);
      expect(find.byType(RichText), findsWidgets);
    });

    testWidgets('the tagline only shows when it is asked for', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const Scaffold(body: AppBrand())));
      final int without = tester.widgetList(find.byType(Text)).length;

      await tester.pumpWidget(
        _app(const Scaffold(body: AppBrand(showTagline: true))),
      );
      final int withTagline = tester.widgetList(find.byType(Text)).length;

      expect(withTagline, greaterThan(without));
    });
  });

  group('FormInput', () {
    testWidgets('shows its label and hint and takes typing', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: FormInput(
              label: 'الوزن',
              hint: '70',
              controller: controller,
            ),
          ),
        ),
      );

      expect(find.text('الوزن'), findsOneWidget);
      expect(find.text('70'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '72.5');
      expect(controller.text, '72.5');
    });

    testWidgets('a hidden field can be shown with the toggle', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      int toggles = 0;

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: FormInput(
              label: 'كلمة المرور',
              hint: '••••',
              controller: controller,
              obscureText: true,
              onToggleVisibility: () => toggles += 1,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      expect(toggles, 1);
    });

    testWidgets('the validator it was given is the one that runs', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      final GlobalKey<FormState> formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Form(
              key: formKey,
              child: FormInput(
                label: 'الاسم',
                hint: '',
                controller: controller,
                validator: (String? value) =>
                    (value ?? '').isEmpty ? 'مطلوب' : null,
              ),
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('مطلوب'), findsOneWidget);
    });

    testWidgets('a read-only field passes the tap to its owner', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      int taps = 0;

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: FormInput(
              label: 'التاريخ',
              hint: '',
              controller: controller,
              readOnly: true,
              onTap: () => taps += 1,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      expect(taps, 1);
    });
  });

  group('PrimaryButton', () {
    testWidgets('shows its label and calls back', (WidgetTester tester) async {
      int taps = 0;

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: PrimaryButton(label: 'حفظ', onPressed: () => taps += 1),
          ),
        ),
      );

      expect(find.text('حفظ'), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      expect(taps, 1);
    });

    testWidgets('while loading it spins and cannot be pressed again', (
      WidgetTester tester,
    ) async {
      int taps = 0;

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: PrimaryButton(
              label: 'حفظ',
              onPressed: () => taps += 1,
              isLoading: true,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('حفظ'), findsNothing);
      await tester.tap(find.byType(ElevatedButton));
      expect(taps, 0);
    });

    testWidgets('an icon is drawn next to the label when given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: PrimaryButton(
              label: 'إضافة',
              onPressed: () {},
              icon: Icons.add,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('a button with no action is disabled', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(body: PrimaryButton(label: 'حفظ', onPressed: null)),
        ),
      );

      final ElevatedButton button = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(button.onPressed, isNull);
    });
  });

  group('showAppMessage', () {
    testWidgets('shows the message in a snack bar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () => showAppMessage(context, 'تم الحفظ'),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('تم الحفظ'), findsOneWidget);
    });
  });
}
