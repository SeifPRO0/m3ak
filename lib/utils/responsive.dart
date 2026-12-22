import 'package:flutter/material.dart';

/// Helper class for responsive layouts across small phones, standard phones,
/// large phones, and tablets.
class Responsive {
  final BuildContext context;
  late final Size size;
  late final double width;
  late final double height;

  Responsive(this.context) {
    size = MediaQuery.sizeOf(context);
    width = size.width;
    height = size.height;
  }

  /// Very small phones (e.g. iPhone SE 1st gen, older Android 320px-359px)
  bool get isCompact => width < 360 || height < 680;

  /// Tablet or wide screen
  bool get isTablet => width >= 600;

  /// Reference width scale factor (390px baseline), safely clamped
  double get widthScale => (width / 390.0).clamp(0.82, 1.25);

  /// Reference height scale factor (844px baseline), safely clamped
  double get heightScale => (height / 844.0).clamp(0.75, 1.20);

  /// Horizontal page padding adapted to device width
  double get horizontalPadding {
    if (isTablet) return 28;
    if (width < 360) return 14;
    return 18;
  }

  /// Scaled font size that never shrinks too tiny or grows uncontrollably
  double sp(double base) => (base * widthScale).clamp(base * 0.85, base * 1.20);

  /// Adaptive spacing
  double gap(double base) => (base * heightScale).clamp(base * 0.72, base * 1.25);

  /// Adaptive grid cross-axis count
  int gridColumns({int phone = 2, int tablet = 3}) => isTablet ? tablet : phone;

  /// Adaptive card aspect ratio to avoid RenderFlex overflow on small screens
  double cardAspectRatio({double phone = 0.98, double compact = 0.90, double tablet = 1.15}) {
    if (isTablet) return tablet;
    if (isCompact) return compact;
    return phone;
  }

  /// Wrap page body with a centered max-width container on wide screens/tablets
  static Widget constrain({required Widget child, double maxWidth = 560}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
