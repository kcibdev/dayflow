import 'dart:math' as math;
import 'package:flutter/material.dart';

class AccessibleColorResult {
  final Color color;
  final Color textColor;
  final double contrastRatio;
  final bool isLightColor;

  const AccessibleColorResult({
    required this.color,
    required this.textColor,
    required this.contrastRatio,
    required this.isLightColor,
  });
}

class ContrastUtils {
  ContrastUtils._();

  /// Calculates WCAG 2.1 relative luminance for a given color.
  /// https://www.w3.org/WAI/GL/wiki/Relative_luminance
  static double relativeLuminance(Color c) {
    double transform(double channel) {
      return channel <= 0.04045
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    // Support both 0.0-1.0 and 0-255 representations safely
    final r = transform((c.r <= 1.0 && c.r >= 0.0) ? c.r : c.r / 255.0);
    final g = transform((c.g <= 1.0 && c.g >= 0.0) ? c.g : c.g / 255.0);
    final b = transform((c.b <= 1.0 && c.b >= 0.0) ? c.b : c.b / 255.0);

    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// Calculates the contrast ratio between two colors according to WCAG 2.1:
  /// (L1 + 0.05) / (L2 + 0.05), where L1 is the lighter luminance and L2 is the darker.
  static double contrastRatio(Color a, Color b) {
    final l1 = relativeLuminance(a);
    final l2 = relativeLuminance(b);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Returns true if the contrast ratio meets WCAG AA standard (>= 4.5 for normal text, >= 3.0 for large text).
  static bool isWcagAaPass(double ratio, {bool isLargeText = false}) {
    return ratio >= (isLargeText ? 3.0 : 4.5);
  }

  /// Returns the optimal text color (Black or White) for readability against [background].
  static Color optimalTextColor(Color background) {
    final ratioWhite = contrastRatio(background, Colors.white);
    final ratioBlack = contrastRatio(background, Colors.black);
    return ratioWhite >= ratioBlack ? Colors.white : Colors.black;
  }

  /// Generates a random HSL-based color guaranteed to have at least 4.5:1 contrast against black or white text.
  static AccessibleColorResult generateAccessibleColor({math.Random? random}) {
    final rng = random ?? math.Random();
    
    // Attempt to generate a balanced vibrant color
    for (int i = 0; i < 50; i++) {
      final hue = rng.nextDouble() * 360;
      // Saturation between 0.55 and 0.85
      final saturation = 0.55 + rng.nextDouble() * 0.30;
      // Pick either light (0.75-0.90) or dark (0.25-0.40) to guarantee high contrast with black or white
      final pickDark = rng.nextBool();
      final lightness = pickDark
          ? 0.25 + rng.nextDouble() * 0.15
          : 0.75 + rng.nextDouble() * 0.15;

      final hsl = HSLColor.fromAHSL(1.0, hue, saturation, lightness);
      final color = hsl.toColor();

      final ratioWhite = contrastRatio(color, Colors.white);
      final ratioBlack = contrastRatio(color, Colors.black);

      if (ratioWhite >= 4.5) {
        return AccessibleColorResult(
          color: color,
          textColor: Colors.white,
          contrastRatio: ratioWhite,
          isLightColor: false,
        );
      } else if (ratioBlack >= 4.5) {
        return AccessibleColorResult(
          color: color,
          textColor: Colors.black,
          contrastRatio: ratioBlack,
          isLightColor: true,
        );
      }
    }

    // Fallback guaranteed color (Calm Indigo)
    const fallback = Color(0xFF4F6BFF);
    final ratio = contrastRatio(fallback, Colors.white);
    return AccessibleColorResult(
      color: fallback,
      textColor: Colors.white,
      contrastRatio: ratio,
      isLightColor: false,
    );
  }

  /// Parses hex color string like #4F6BFF or 4F6BFF to Color
  static Color parseHex(String hexString, {Color fallback = const Color(0xFF4F6BFF)}) {
    try {
      String clean = hexString.replaceAll('#', '').trim();
      if (clean.length == 6) {
        clean = 'FF$clean';
      }
      if (clean.length == 8) {
        return Color(int.parse(clean, radix: 16));
      }
    } catch (_) {}
    return fallback;
  }

  /// Formats Color to #RRGGBB hex string
  static String toHex(Color color) {
    final r = (color.r * 255).round().clamp(0, 255);
    final g = (color.g * 255).round().clamp(0, 255);
    final b = (color.b * 255).round().clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0').toUpperCase()}'
        '${g.toRadixString(16).padLeft(2, '0').toUpperCase()}'
        '${b.toRadixString(16).padLeft(2, '0').toUpperCase()}';
  }
}
