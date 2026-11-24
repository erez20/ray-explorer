import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:map_torch/main.dart';

void main() {
  testWidgets('Map screen keeps OpenStreetMap attribution visible', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(
      find.text('You have pushed the button this many times:'),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
