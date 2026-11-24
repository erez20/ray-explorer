import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/widgets/brass_controls/brass_widgets.dart';

class LockControlWidget extends StatelessWidget {
  final bool locked;
  final VoidCallback onPressed;
  final String lockLabel;
  final String unlockLabel;
  const LockControlWidget({
    super.key,
    required this.locked,
    required this.onPressed,
    this.lockLabel = 'Lock',
    this.unlockLabel = 'Unlock',
  });
  @override
  Widget build(BuildContext context) => BrassButton(
    tooltip: locked ? unlockLabel : lockLabel,
    selected: locked,
    icon: locked ? Icons.lock_outline : Icons.lock_open_rounded,
    onPressed: onPressed,
  );
}
