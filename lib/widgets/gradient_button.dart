import 'package:flutter/cupertino.dart';

import '../theme.dart';

/// The app's main button: a pill, or a circle when it only holds an icon.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color,
    this.padding = EdgeInsets.zero,
  });

  static const _size = 44.0;

  /// The button is disabled when this is null.
  final VoidCallback? onPressed;
  final Widget child;

  /// Replaces the gradient, for example to show success or failure.
  final Color? color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: EdgeInsets.zero,
    minimumSize: const Size.square(_size),
    onPressed: onPressed,
    child: Container(
      constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
      padding: padding,
      foregroundDecoration: onPressed == null
          ? BoxDecoration(
              color: CupertinoColors.systemGrey.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(_size / 2),
            )
          : null,
      decoration: BoxDecoration(
        color: color,
        gradient: color == null ? AppColors.brandGradient : null,
        borderRadius: BorderRadius.circular(_size / 2),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: IconTheme.merge(
          data: const IconThemeData(color: CupertinoColors.white, size: 22),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: CupertinoColors.white),
            child: child,
          ),
        ),
      ),
    ),
  );
}
