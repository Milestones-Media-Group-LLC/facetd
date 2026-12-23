import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:host_shell/main.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';

class _ThrowingChild extends StatelessWidget {
  const _ThrowingChild();

  @override
  Widget build(BuildContext context) {
    throw StateError('Simulated a11y fault');
  }
}

void main() {
  test('all ThemePreset palettes satisfy WCAG 2.2 SC 1.4.3 and SC 1.4.11', () {
    DtcgColorValue toDtcg(Color c) => DtcgColorValue(c.toARGB32());

    for (final preset in ThemePreset.values) {
      final tokens = resolveShowcaseDesignTokens(preset);
      final violations = validateSurfacePaletteContrast(
        mode: preset.name,
        background: toDtcg(tokens.surfaceBackground.color),
        surface: toDtcg(tokens.surfaceSurface.color),
        primary: toDtcg(tokens.surfacePrimary.color),
        onPrimary: toDtcg(tokens.surfaceOnPrimary.color),
        textPrimary: toDtcg(tokens.surfaceTextPrimary.color),
        textSecondary: toDtcg(tokens.surfaceTextSecondary.color),
        error: toDtcg(tokens.surfaceError.color),
        onError: toDtcg(tokens.surfaceOnError.color),
        border: toDtcg(tokens.surfaceBorder.color),
      );
      expect(
        violations,
        isEmpty,
        reason:
            'WCAG contrast violations in ${preset.name}:\n'
            '${violations.join('\n')}',
      );
    }
  });

  for (final preset in ThemePreset.values) {
    testWidgets('dashboard meets accessibility guidelines (${preset.label})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      final bus = MicroContractBus();
      final registry = buildHostRegistry(bus);
      addTearDown(() async {
        await registry.dispose();
        bus.dispose();
      });

      try {
        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));
        if (preset != ThemePreset.baseline) {
          await tester.tap(find.text(preset.label));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
        }

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    });
  }

  group('Runtime resilience surfaces accessibility', () {
    testWidgets('MicroBoundary fallback meets a11y guidelines and compact bounds', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      final semantics = tester.ensureSemantics();
      try {
        for (final size in const [
          Size(800, 600),
          Size(198, 242),
          Size(844, 390),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(useMaterial3: true),
              localizationsDelegates: const [FacetdLocalizations.delegate],
              home: MicroBoundary(
                scope: scope,
                onDismiss: () {},
                child: const _ThrowingChild(),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (size == const Size(800, 600)) {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          }
        }
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('FacetdRetryPage meets a11y guidelines and compact bounds', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        for (final size in const [
          Size(800, 600),
          Size(198, 242),
          Size(844, 390),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(useMaterial3: true),
              localizationsDelegates: const [FacetdLocalizations.delegate],
              home: FacetdRetryPage(
                mfeId: 'catalog',
                error: StateError('network offline'),
                exhausted: true,
                onRetry: () {},
                onBack: () {},
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (size == const Size(800, 600)) {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          }
        }
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('CapabilityDeniedPage meets a11y guidelines and compact bounds', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        for (final size in const [
          Size(800, 600),
          Size(198, 242),
          Size(844, 390),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(useMaterial3: true),
              localizationsDelegates: const [FacetdLocalizations.delegate],
              home: CapabilityDeniedPage(
                missing: const {'billing.write'},
                onBack: () {},
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (size == const Size(800, 600)) {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          }
        }
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('FacetdBundlesPanel Retry button meets >=48x48dp tap target guideline', (
      tester,
    ) async {
      final loader = FacetdLoader(
        maxAttempts: 1,
        ensureLoaded: (id) async => throw StateError('failed $id'),
      );
      addTearDown(loader.dispose);

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            localizationsDelegates: const [FacetdLocalizations.delegate],
            home: Scaffold(
              body: FacetdBundlesPanel(
                loader: loader,
                mfeIds: const ['catalog'],
                onRetry: (_) {},
              ),
            ),
          ),
        );

        await expectLater(loader.load('catalog'), throwsA(isA<StateError>()));
        await tester.pump();

        final retrySize = tester.getSize(
          find.byKey(const Key('retry_catalog')),
        );
        expect(retrySize.width, greaterThanOrEqualTo(48));
        expect(retrySize.height, greaterThanOrEqualTo(48));

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    });
  });

  group('WCAG 2.2.2 reduced-motion and pause/resume controls', () {
    testWidgets(
      'sync animation halts when MediaQuery.disableAnimations is true',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        final bus = MicroContractBus();
        final registry = buildHostRegistry(bus);
        addTearDown(() async {
          await registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump();

        final rotation = tester.widget<RotationTransition>(
          find.ancestor(
            of: find.byIcon(Icons.sync),
            matching: find.byType(RotationTransition),
          ),
        );
        final initialTurns = rotation.turns.value;
        await tester.pump(const Duration(milliseconds: 500));
        expect(rotation.turns.value, equals(initialTurns));

        final toggle = tester.widget<IconButton>(
          find.byKey(const Key('toggle_sync_animation')),
        );
        expect(toggle.onPressed, isNull);
        expect(toggle.tooltip, 'Sync animation paused (reduced motion)');
      },
    );

    testWidgets(
      'pause and resume button stops and restarts the sync animation',
      (tester) async {
        final bus = MicroContractBus();
        final registry = buildHostRegistry(bus);
        addTearDown(() async {
          await registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 100));

        final rotation = tester.widget<RotationTransition>(
          find.ancestor(
            of: find.byIcon(Icons.sync),
            matching: find.byType(RotationTransition),
          ),
        );
        final runningStart = rotation.turns.value;
        await tester.pump(const Duration(milliseconds: 300));
        expect(rotation.turns.value, isNot(equals(runningStart)));

        // Pause the sync animation.
        final toggleFinder = find.byKey(const Key('toggle_sync_animation'));
        await tester.ensureVisible(toggleFinder);
        await tester.tap(toggleFinder);
        await tester.pump();

        final pausedValue = rotation.turns.value;
        await tester.pump(const Duration(milliseconds: 400));
        expect(rotation.turns.value, equals(pausedValue));
        expect(
          tester.widget<IconButton>(toggleFinder).tooltip,
          'Resume sync animation',
        );

        // Resume the sync animation.
        await tester.tap(toggleFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(rotation.turns.value, isNot(equals(pausedValue)));
        expect(
          tester.widget<IconButton>(toggleFinder).tooltip,
          'Pause sync animation',
        );
      },
    );
  });
}
