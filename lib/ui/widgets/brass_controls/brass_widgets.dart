import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';

class BrassSurface extends StatelessWidget {
  final Widget child;
  final bool circular;
  final EdgeInsets padding;
  const BrassSurface({
    super.key,
    required this.child,
    this.circular = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: circular ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circular ? null : BorderRadius.circular(7),
      border: Border.all(color: AppColors.brassDark, width: 1),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.brassLight,
          AppColors.brassMid,
          AppColors.brassLight,
          AppColors.brassDark,
        ],
        stops: [0, .25, .52, 1],
      ),
      boxShadow: const [
        BoxShadow(
          color: AppColors.brassShadow,
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(1.5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circular ? null : BorderRadius.circular(5),
          border: Border.all(
            color: AppColors.brassLight.withValues(alpha: .8),
            width: .7,
          ),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.brassLight,
              AppColors.brassMid,
              AppColors.brassLight,
            ],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

class BrassPlaque extends StatelessWidget {
  final String text;
  final TextStyle style;
  const BrassPlaque({
    super.key,
    required this.text,
    this.style = AppFonts.instrumentHeading,
  });
  @override
  Widget build(BuildContext context) => BrassSurface(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: style.copyWith(color: AppColors.instrumentInk),
      ),
    ),
  );
}

class BrassButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final String? label;
  final bool? selected;
  const BrassButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.label,
    this.selected,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      enabled: onPressed != null,
      toggled: selected,
      label: tooltip,
      child: Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: label == null
                ? const CircleBorder()
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
            child: BrassSurface(
              circular: label == null,
              padding: EdgeInsets.zero,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: label == null ? 0 : 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (label != null) ...[
                        Text(
                          label!,
                          style: AppFonts.instrumentHeading.copyWith(
                            fontSize: 13,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Icon(icon, size: 21, color: AppColors.instrumentInk),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class NauticalDivider extends StatelessWidget {
  const NauticalDivider({super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Container(height: .6, color: AppColors.instrumentOutline),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 5),
        child: Icon(
          Icons.auto_awesome,
          color: AppColors.instrumentAccent,
          size: 10,
        ),
      ),
      Expanded(
        child: Container(height: .6, color: AppColors.instrumentOutline),
      ),
    ],
  );
}
