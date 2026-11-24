import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:map_torch/core/di/di.dart';
import 'package:map_torch/main/injection/injection.dart';
import 'package:map_torch/main/map_torch_app.dart';

void main() {
  setUp(configureDependencies);
  tearDown(() async => getIt.reset());
  testWidgets('Map screen keeps OpenStreetMap attribution visible', (
    tester,
  ) async {
    await tester.pumpWidget(const MapTorchApp());
    await tester.pumpAndSettle();
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(
      find.text('You have pushed the button this many times:'),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
