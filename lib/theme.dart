import 'package:flutter/cupertino.dart';

/// Every colour switches automatically between light and dark mode.
/// Use `AppColors.x.resolveFrom(context)` when painting by hand.
abstract final class AppColors {
  static const accent = CupertinoColors.systemBlue;

  static const backgroundTop = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFCFE3FF),
    darkColor: Color(0xFF14233F),
  );
  static const backgroundBottom = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE9DDFB),
    darkColor: Color(0xFF0B0B14),
  );

  static const glassFill = CupertinoDynamicColor.withBrightness(
    color: Color(0x80FFFFFF),
    darkColor: Color(0x1FFFFFFF),
  );
  static const glassRim = CupertinoDynamicColor.withBrightness(
    color: Color(0xE6FFFFFF),
    darkColor: Color(0x66FFFFFF),
  );
}

abstract final class AppSpacing {
  static const small = 8.0;
  static const medium = 16.0;
  static const large = 24.0;
}

/// Room that scrolling content leaves for the floating bars.
abstract final class AppLayout {
  static const topBar = 100.0;
  static const linkBar = 76.0;
  static const tabBar = 84.0;
}
