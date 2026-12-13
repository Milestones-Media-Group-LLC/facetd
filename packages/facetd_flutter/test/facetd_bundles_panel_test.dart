import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class _StubModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}
}

void main() {
  Widget buildPanel({
    required FacetdLoader loader,
    List<String> mfeIds = const [],
    void Function(String)? onRetry,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: FacetdBundlesPanel(
          loader: loader,
          mfeIds: mfeIds,
          onRetry: onRetry,
        ),
      ),
    );
  }

  group('FacetdBundlesPanel', () {
    testWidgets('shows empty text when no mfeIds and no activity', (
      tester,
    ) async {
      final loader = FacetdLoader(ensureLoaded: (_) async => _StubModule());
      addTearDown(loader.dispose);

      await tester.pumpWidget(buildPanel(loader: loader));
      expect(find.text('No MFE load activity yet.'), findsOneWidget);
    });

    testWidgets('seeds display with mfeIds in FacetdIdle state', (
      tester,
    ) async {
      final loader = FacetdLoader(ensureLoaded: (_) async => _StubModule());
      addTearDown(loader.dispose);

      await tester.pumpWidget(
        buildPanel(loader: loader, mfeIds: const ['order', 'catalog']),
      );

      // Alphabetical order: catalog then order
      expect(find.text('catalog: FacetdIdle'), findsOneWidget);
      expect(find.text('order: FacetdIdle'), findsOneWidget);
      expect(find.text('No MFE load activity yet.'), findsNothing);
    });

    testWidgets('updates display when loader emits reports', (tester) async {
      final completer = Completer<MicroAppModule>();
      final loader = FacetdLoader(ensureLoaded: (_) => completer.future);
      addTearDown(loader.dispose);

      await tester.pumpWidget(
        buildPanel(loader: loader, mfeIds: const ['catalog']),
      );

      expect(find.text('catalog: FacetdIdle'), findsOneWidget);

      final loadFuture = loader.load('catalog');
      await tester.pump();

      expect(find.text('catalog: FacetdLoading (started)'), findsOneWidget);

      completer.complete(_StubModule());
      await loadFuture;
      await tester.pump();

      expect(find.text('catalog: FacetdLoaded (succeeded)'), findsOneWidget);
    });

    testWidgets('shows retry button when load fails and onRetry is provided', (
      tester,
    ) async {
      final loader = FacetdLoader(
        maxAttempts: 1,
        ensureLoaded: (id) async => throw Exception('Network error for $id'),
      );
      addTearDown(loader.dispose);

      final retried = <String>[];
      await tester.pumpWidget(
        buildPanel(
          loader: loader,
          mfeIds: const ['catalog'],
          onRetry: retried.add,
        ),
      );

      expect(find.byType(TextButton), findsNothing);

      await expectLater(loader.load('catalog'), throwsA(isA<Exception>()));
      await tester.pump();

      expect(
        find.textContaining(
          'catalog: FacetdLoadFailed (exhausted) — Exception: Network error for catalog',
        ),
        findsOneWidget,
      );
      expect(find.byType(TextButton), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(retried, equals(['catalog']));
    });

    testWidgets('does not show retry button when onRetry is null', (
      tester,
    ) async {
      final loader = FacetdLoader(
        maxAttempts: 1,
        ensureLoaded: (id) async => throw Exception('Failed'),
      );
      addTearDown(loader.dispose);

      await tester.pumpWidget(
        buildPanel(loader: loader, mfeIds: const ['catalog'], onRetry: null),
      );

      await expectLater(loader.load('catalog'), throwsA(isA<Exception>()));
      await tester.pump();

      expect(find.textContaining('catalog: FacetdLoadFailed'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('cancels subscription on dispose cleanly', (tester) async {
      final loader = FacetdLoader(ensureLoaded: (_) async => _StubModule());
      addTearDown(loader.dispose);

      await tester.pumpWidget(
        buildPanel(loader: loader, mfeIds: const ['catalog']),
      );
      expect(find.text('catalog: FacetdIdle'), findsOneWidget);

      // Unmount the widget
      await tester.pumpWidget(const SizedBox.shrink());

      // Trigger load after dispose - should not throw any FlutterError or setState exception
      await loader.load('catalog');
    });
  });
}
