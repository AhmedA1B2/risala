import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/home/home_view.dart';

/// WCAG 2.1 relative luminance.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('palettes', () {
    for (var i = 0; i < risalaPalettes.length; i++) {
      final p = risalaPalettes[i];

      test('theme $i meets WCAG AA for text', () {
        // Body text and its muted variant on both reading layers.
        expect(_contrast(p.ink, p.surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink, p.surfaceRaised), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.inkMuted, p.surface), greaterThanOrEqualTo(4.5));
        expect(
          _contrast(p.inkMuted, p.surfaceRaised),
          greaterThanOrEqualTo(4.5),
        );
        // Accent is used for links, active icons and verse numbers.
        expect(_contrast(p.accent, p.surface), greaterThanOrEqualTo(4.5));
        // Filled controls and headers.
        expect(_contrast(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onGround, p.ground), greaterThanOrEqualTo(4.5));
        // Text on a selected verse or row.
        expect(_contrast(p.ink, p.highlight), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink, p.wordHighlight), greaterThanOrEqualTo(4.5));
      });
    }

    test('an unknown theme index falls back to the first theme', () {
      expect(paletteFor(-1), same(risalaPalettes.first));
      expect(paletteFor(99), same(risalaPalettes.first));
    });
  });

  group('octagram', () {
    test('is a closed sixteen-sided outline inside its radius', () {
      const centre = Offset(50, 50);
      final bounds = octagramPath(centre, 40).getBounds();
      expect(bounds.center.dx, closeTo(50, 0.01));
      expect(bounds.center.dy, closeTo(50, 0.01));
      expect(bounds.width, closeTo(80, 0.01));
      expect(bounds.height, closeTo(80, 0.01));
    });
  });

  group('search normalisation', () {
    test('Arabic ignores vowel marks and letter variants', () {
      expect(normalizeArabic('ٱلرَّحْمَٰنِ'), normalizeArabic('الرحمن'));
      expect(normalizeArabic('الهُدَى'), normalizeArabic('الهدي'));
      expect(normalizeArabic('رَحْمَة'), normalizeArabic('رحمه'));
    });

    test('Latin is forgiving about hyphens and doubled letters', () {
      expect(normalizeLatin('Ar-Rahmaan'), contains(normalizeLatin('rahman')));
      expect(normalizeLatin('Al-Faatiha'), contains(normalizeLatin('fatiha')));
      expect(normalizeLatin("Al-An'aam"), contains(normalizeLatin('anam')));
    });
  });
}
