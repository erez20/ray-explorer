import 'package:flutter/widgets.dart';

void setAppLifecycle({required AppLifecycleState state}) {
  final binding = WidgetsBinding.instance;
  const states = [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  var current = states.indexOf(
    binding.lifecycleState ?? AppLifecycleState.detached,
  );
  if (current < 0) {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    current = 0;
  }
  final target = states.indexOf(state);
  assert(target >= 0);
  while (current != target) {
    current += current < target ? 1 : -1;
    binding.handleAppLifecycleStateChanged(states[current]);
  }
}
