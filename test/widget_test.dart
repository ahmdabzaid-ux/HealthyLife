import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/main.dart';

void main() {
  testWidgets('HealthyLife app starts successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HealthyLifeApp());

    expect(find.byType(HealthyLifeApp), findsOneWidget);
  });
}
