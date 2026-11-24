import 'package:flutter/widgets.dart';

class ScrollSurfaceWidget extends StatelessWidget {
  final Widget child;
  const ScrollSurfaceWidget({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: Image.asset(
            'assets/images/parchment_scroll.png',
            scale: 4,
            fit: BoxFit.fill,
            centerSlice: const Rect.fromLTRB(40, 35, 322, 236.5),
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
      Positioned.fill(child: child),
    ],
  );
}
