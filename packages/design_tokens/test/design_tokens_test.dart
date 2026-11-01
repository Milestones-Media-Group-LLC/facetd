import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';

void main() {
  group('MfeDesignTokens', () {
    test('baseline factory creates tokens with expected defaults', () {
      final tokens = MfeDesignTokens.baseline();

      expect(tokens.surfaceBackground.color, const Color(0xFFFFFFFF));
      expect(tokens.surfacePrimary.color, const Color(0xFF2196F3));
      expect(tokens.surfaceTextPrimary.color, const Color(0xFF212121));

      expect(tokens.spacingNone.value, 0.0);
      expect(tokens.spacingMd.value, 16.0);

      expect(tokens.radiusSmall.value, 4.0);
      expect(tokens.radiusLarge.value, 16.0);
    });

    test('copyWith updates specified fields', () {
      final tokens = MfeDesignTokens.baseline();
      final updated = tokens.copyWith(
        surfaceBackground: const SurfaceBackground(Color(0xFF000000)),
        spacingMd: const SpacingMd(20.0),
      );

      expect(updated.surfaceBackground.color, const Color(0xFF000000));
      expect(updated.spacingMd.value, 20.0);
      // Other fields should remain the same
      expect(updated.surfacePrimary.color, const Color(0xFF2196F3));
    });

    test('lerp interpolates values', () {
      final tokens1 = MfeDesignTokens.baseline();
      final tokens2 = MfeDesignTokens.baseline().copyWith(
        surfaceBackground: const SurfaceBackground(Color(0xFF000000)),
        spacingMd: const SpacingMd(32.0),
      );

      final lerped = tokens1.lerp(tokens2, 0.5);

      final expectedColor = Color.lerp(
        const Color(0xFFFFFFFF),
        const Color(0xFF000000),
        0.5,
      )!;
      expect(lerped.surfaceBackground.color.value, expectedColor.value);

      expect(lerped.spacingMd.value, 24.0);
    });
  });
}
