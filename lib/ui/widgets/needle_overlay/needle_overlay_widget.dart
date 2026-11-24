import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class NeedleOverlayWidget extends StatelessWidget {
  final Offset origin;
  const NeedleOverlayWidget({super.key, required this.origin});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        Positioned(
          left: origin.dx - 18,
          top: origin.dy - 2,
          child: SvgPicture.asset(
            'assets/images/navigation_needle.svg',
            width: 36,
            height: 72,
            semanticsLabel: 'Map location needle',
          ),
        ),
      ],
    ),
  );
}
