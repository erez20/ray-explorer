import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/lifecycle_repo_impl.dart';
import 'package:ray_explorer/data/sources/device/lifecycle/lifecycle_source_impl.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';

import 'support/app_lifecycle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => setAppLifecycle(state: AppLifecycleState.resumed));
  tearDown(() => setAppLifecycle(state: AppLifecycleState.resumed));

  test(
    'Lifecycle source reports initial background state and foreground return',
    () async {
      setAppLifecycle(state: AppLifecycleState.paused);
      final source = LifecycleSourceImpl();
      final repo = LifecycleRepoImpl(source: source);
      final events = <AppActivity?>[];
      final subscription = repo.watchActivity().listen(
        (response) => events.add(response.data),
      );
      await pumpEventQueue();
      expect(events, [AppActivity.background]);
      setAppLifecycle(state: AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(events.last, AppActivity.foreground);
      await subscription.cancel();
      await repo.dispose();
    },
  );

  test(
    'Lifecycle source gives late listeners the current state and reconnects',
    () async {
      final source = LifecycleSourceImpl();
      final first = source.watchActivity().listen((_) {});
      await pumpEventQueue();
      setAppLifecycle(state: AppLifecycleState.inactive);
      expect(await source.watchActivity().first, AppActivity.background);
      await first.cancel();
      setAppLifecycle(state: AppLifecycleState.resumed);
      expect(await source.watchActivity().first, AppActivity.foreground);
      await source.dispose();
    },
  );
}
