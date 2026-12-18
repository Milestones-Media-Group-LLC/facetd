import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:host_shell/main.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class _StubModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}
}

class _ThrowingChild extends StatelessWidget {
  const _ThrowingChild();

  @override
  Widget build(BuildContext context) {
    throw StateError('Simulated a11y fault');
  }
}

void main() {
  for (final preset in [ThemePreset.baseline, ThemePreset.dark]) {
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

        // Suppress unused warning for _StubModule reference
        expect(_StubModule(), isA<MicroAppModule>());
      } finally {
        semantics.dispose();
      }
    });
  });
}
