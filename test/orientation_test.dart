import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/orientation_repo_impl.dart';
import 'package:ray_explorer/data/sources/device/display/orientation_source.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/orientation/set_orientation_lock_use_case.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final commands = <List<Object?>>[];
  var fail = false;
  setUp(() {
    commands.clear();
    fail = false;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          if (fail) throw PlatformException(code: 'unavailable');
          commands.add(List<Object?>.from(call.arguments as List));
        }
        return null;
      },
    );
  });
  tearDown(
    () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );

  for (final portrait in [true, false]) {
    testWidgets(
      'Orientation lock preserves the current ${portrait ? 'portrait' : 'landscape'} axis',
      (tester) async {
        tester.view.physicalSize = portrait
            ? const Size(390, 844)
            : const Size(844, 390);
        addTearDown(tester.view.resetPhysicalSize);
        final repo = OrientationRepoImpl(source: OrientationSource());
        final action = SetOrientationLockUseCase(repo: repo);
        expect(
          await action.exec(
            const SetOrientationLockUseCaseParams(locked: true),
          ),
          isA<Success<void>>(),
        );
        expect(
          commands.single,
          portrait
              ? [
                  'DeviceOrientation.portraitUp',
                  'DeviceOrientation.portraitDown',
                ]
              : [
                  'DeviceOrientation.landscapeLeft',
                  'DeviceOrientation.landscapeRight',
                ],
        );
        await repo.dispose();
        expect(commands.last, isEmpty);
      },
    );
  }

  test(
    'Disposing an unused orientation service leaves system preferences alone',
    () async {
      final repo = OrientationRepoImpl(source: OrientationSource());
      await repo.dispose();
      expect(commands, isEmpty);
    },
  );

  test(
    'Failed orientation request returns failure and later requests recover',
    () async {
      final repo = OrientationRepoImpl(source: OrientationSource());
      final action = SetOrientationLockUseCase(repo: repo);
      fail = true;
      expect(
        await action.exec(const SetOrientationLockUseCaseParams(locked: true)),
        isA<Failure<void>>(),
      );
      fail = false;
      expect(
        await action.exec(const SetOrientationLockUseCaseParams(locked: false)),
        isA<Success<void>>(),
      );
      await repo.dispose();
    },
  );
}
