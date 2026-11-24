import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:map_torch/ui/screens/map/widgets/map_attribution/map_attribution_widget.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

void main() {
  late UrlLauncherPlatform originalLauncher;

  setUp(() => originalLauncher = UrlLauncherPlatform.instance);
  tearDown(() => UrlLauncherPlatform.instance = originalLauncher);

  testWidgets('Credits opens the OpenStreetMap copyright page', (tester) async {
    final launcher = _CreditsLauncher();
    UrlLauncherPlatform.instance = launcher;
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MapAttributionWidget())),
    );

    await tester.tap(find.text('© OpenStreetMap contributors'));
    await tester.pump();

    expect(launcher.requestedUrl, 'https://www.openstreetmap.org/copyright');
    expect(find.byType(SnackBar), findsNothing);
  });

  for (final throwsError in [false, true]) {
    testWidgets(
      'Credits reports ${throwsError ? 'platform exceptions' : 'a rejected launch'}',
      (tester) async {
        UrlLauncherPlatform.instance = _CreditsLauncher(
          opened: false,
          throwsError: throwsError,
        );
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MapAttributionWidget())),
        );

        await tester.tap(find.text('© OpenStreetMap contributors'));
        await tester.pumpAndSettle();

        expect(find.text('Could not open the credits page.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

class _CreditsLauncher extends UrlLauncherPlatform {
  final bool opened;
  final bool throwsError;
  String? requestedUrl;

  _CreditsLauncher({this.opened = true, this.throwsError = false});

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    requestedUrl = url;
    if (throwsError) throw PlatformException(code: 'unavailable');
    return opened;
  }
}
