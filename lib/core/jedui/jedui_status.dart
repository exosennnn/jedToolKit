import 'package:flutter/cupertino.dart';

import '../settings/app_settings.dart';

/// Semantic colors (pass / warning / fail) that respect the Monochrome accent.
///
/// In Monochrome there is no green / orange / red: state is carried by the
/// icon and the label, and the colors fall back to black / white / greys.
/// Every other accent keeps the normal Apple system colors.
class JedStatus {
  JedStatus._();

  static bool get isMono => AppSettings.instance.accentName == 'Monochrome';

  /// Good / passed / connected.
  static Color pass(BuildContext c) => isMono
      ? CupertinoColors.label.resolveFrom(c)
      : CupertinoColors.systemGreen.resolveFrom(c);

  /// Partial / warning / attention.
  static Color warn(BuildContext c) => isMono
      ? CupertinoColors.systemGrey2.resolveFrom(c)
      : CupertinoColors.systemOrange.resolveFrom(c);

  /// Failed / error / critical.
  static Color fail(BuildContext c) => isMono
      ? CupertinoColors.systemGrey.resolveFrom(c)
      : CupertinoColors.systemRed.resolveFrom(c);

  /// Caution that is milder than [warn] (yellow in color mode).
  static Color caution(BuildContext c) => isMono
      ? CupertinoColors.systemGrey3.resolveFrom(c)
      : CupertinoColors.systemYellow.resolveFrom(c);

  /// Text / icon color to draw on top of [bg].
  /// Normal accents keep white (unchanged). In Monochrome the background can
  /// be white (dark mode) or light grey, so pick whichever of black / white
  /// has the better contrast.
  static Color on(Color bg) {
    if (!isMono) return CupertinoColors.white;
    final l = bg.withAlpha(255).computeLuminance();
    final whiteContrast = 1.05 / (l + 0.05);
    final blackContrast = (l + 0.05) / 0.05;
    return whiteContrast >= blackContrast
        ? CupertinoColors.white
        : CupertinoColors.black;
  }
}
