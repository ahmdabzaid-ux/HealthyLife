import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/workout_models.dart';
import 'package:healthylife/screens/workouts/workout_split_preview_screen.dart';
import 'package:healthylife/screens/workouts/workout_splits_screen.dart';
import 'package:healthylife/screens/workouts/workout_ui.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/workout_catalog.dart';
import 'package:healthylife/services/workout_plan_selection_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The split catalogue: the search, the empty answer and opening a split.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
  });

  Future<void> pumpCatalogue(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        supportedLocales: <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: WorkoutSplitsScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('every split in the catalogue is listed', (
    WidgetTester tester,
  ) async {
    await pumpCatalogue(tester);

    for (final WorkoutSplit split in WorkoutCatalog.splits) {
      expect(
        find.text(split.titleEn),
        findsWidgets,
        reason: '${split.id} is missing from the catalogue',
      );
    }
  });

  testWidgets('searching by the English name narrows the list', (
    WidgetTester tester,
  ) async {
    await pumpCatalogue(tester);

    await tester.enterText(find.byType(TextField), 'push');
    await tester.pumpAndSettle();

    expect(find.text('Push / Pull / Legs'), findsOneWidget);
    expect(find.text('Arnold Split'), findsNothing);
  });

  testWidgets('searching by the Arabic name works too', (
    WidgetTester tester,
  ) async {
    await pumpCatalogue(tester);

    await tester.enterText(find.byType(TextField), 'أرنولد');
    await tester.pumpAndSettle();

    expect(find.text('Arnold Split'), findsOneWidget);
    expect(find.text('Push / Pull / Legs'), findsNothing);
  });

  testWidgets('a search with no answer says so instead of showing nothing', (
    WidgetTester tester,
  ) async {
    await pumpCatalogue(tester);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutSplitCard), findsNothing);
    expect(find.byType(Text), findsWidgets);
  });

  testWidgets('the clear button puts the whole list back', (
    WidgetTester tester,
  ) async {
    await pumpCatalogue(tester);

    await tester.enterText(find.byType(TextField), 'push');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Arnold Split'), findsWidgets);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('tapping a split opens its page', (WidgetTester tester) async {
    await pumpCatalogue(tester);

    await tester.enterText(find.byType(TextField), 'upper');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upper / Lower'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(WorkoutSplitPreviewScreen), findsOneWidget);
  });

  testWidgets('the split the user picked is marked in the list', (
    WidgetTester tester,
  ) async {
    await WorkoutPlanSelectionRepository().selectSplit('upper_lower');

    await pumpCatalogue(tester);

    final WorkoutSplitCard marked = tester
        .widgetList<WorkoutSplitCard>(find.byType(WorkoutSplitCard))
        .firstWhere((WorkoutSplitCard card) => card.isSelected);
    expect(marked.split.id, 'upper_lower');
  });
}
