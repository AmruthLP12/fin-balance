import 'package:flutter/material.dart';

/// Centralized layout, padding, and corner radius tokens for FinBalance.
class AppSpacing {
  AppSpacing._();

  // Spacing Scale
  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double quadruple = 40.0;

  // Screen Insets
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: 16.0,
    vertical: 16.0,
  );

  /// Scroll padding that also clears the system navigation bar (edge-to-edge),
  /// so the last item is not hidden under it. [bottom] is the extra space below.
  static EdgeInsets scrollPadding(BuildContext context,
          {double bottom = md, double side = md}) =>
      EdgeInsets.fromLTRB(
          side, md, side, bottom + MediaQuery.paddingOf(context).bottom);

  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(12.0);

  // Border Radius
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 20.0;
  static const double radiusPill = 999.0;

  static const BorderRadius borderRadiusSm = BorderRadius.all(
    Radius.circular(radiusSm),
  );
  static const BorderRadius borderRadiusMd = BorderRadius.all(
    Radius.circular(radiusMd),
  );
  static const BorderRadius borderRadiusLg = BorderRadius.all(
    Radius.circular(radiusLg),
  );
  static const BorderRadius borderRadiusPill = BorderRadius.all(
    Radius.circular(radiusPill),
  );

  // Touch Target Minimums
  static const double minTouchTarget = 48.0;
  static const double buttonHeight = 48.0;
  static const double compactButtonHeight = 36.0;
}
