import 'package:flutter/cupertino.dart';

/// The palette of the app icon: orange, pink and violet.
///
/// Most colours switch automatically between light and dark mode. Use
/// `AppColors.x.resolveFrom(context)` when painting by hand.
abstract final class AppColors {
  /// Links, selected tabs and icons.
  static const accent = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFD01C65),
    darkColor: Color(0xFFFF6FA3),
  );

  /// Main buttons.
  static const brandGradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [Color(0xFFFF7A2F), Color(0xFFF5317F), Color(0xFF8F3FE0)],
  );

  /// The screen background, from the bottom left to the top right.
  static const background = [
    CupertinoDynamicColor.withBrightness(
      color: Color(0xFFFFE6CC),
      darkColor: Color(0xFF32160F),
    ),
    CupertinoDynamicColor.withBrightness(
      color: Color(0xFFFFDFEA),
      darkColor: Color(0xFF1C0C1B),
    ),
    CupertinoDynamicColor.withBrightness(
      color: Color(0xFFE8DCFF),
      darkColor: Color(0xFF26124A),
    ),
  ];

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
