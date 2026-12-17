/// Type scale, in logical pixels. Every `fontSize` in the app should be one
/// of these. Names follow Apple's text styles so the hierarchy is explicit.
class AppFontSize {
  AppFontSize._();

  static const double caption2 = 11; // smallest legible size: badges, meta
  static const double caption = 12;
  static const double footnote = 13;
  static const double callout = 14;
  static const double body = 15;
  static const double headline = 17;
  static const double title3 = 20;
  static const double title2 = 22;
  static const double title1 = 28;
}

/// Size-specific tracking for Inter, from Inter's dynamic-metrics formula
/// (-0.0223 + 0.185·e^(-0.1745·size)) em: small text opens up, large text
/// tightens.
class AppTracking {
  AppTracking._();

  static const double caption2 = 0.05;
  static const double caption = 0.0;
  static const double footnote = -0.04;
  static const double callout = -0.09;
  static const double body = -0.13;
  static const double headline = -0.22;
  static const double title3 = -0.33;
  static const double title2 = -0.4;
  static const double title1 = -0.59;
}

/// Corner radii. Pick by surface size: small chips use [xs]/[sm], controls
/// [md], cards and sheets [lg], large panels and pills [xl].
class AppRadius {
  AppRadius._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}
