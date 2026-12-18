import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart' hide FakeFacetdClock;
import 'package:facetd_runtime/facetd_runtime.dart' as runtime;
import 'package:material_ui/material_ui.dart';

class _CustomSpanishL10n extends FacetdLocalizations {
  const _CustomSpanishL10n();

  @override
  String get faultTitle => 'Esta sección dejó de funcionar';

  @override
  String get retryLabel => 'Reintentar';

  @override
  String get goBackLabel => 'Volver';

  @override
  String get accessDeniedTitle => 'Acceso denegado';
}

class _SpanishDelegate extends LocalizationsDelegate<FacetdLocalizations> {
  const _SpanishDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<FacetdLocalizations> load(Locale locale) =>
      SynchronousFuture<FacetdLocalizations>(const _CustomSpanishL10n());

  @override
  bool shouldReload(_SpanishDelegate old) => false;
}

class _AlwaysThrows extends StatelessWidget {
  const _AlwaysThrows();

  @override
  Widget build(BuildContext context) {
    throw StateError('boom');
  }
}

class _StubMod extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    return MaterialPage<Object?>(
      key: key,
      name: settings.name,
      child: Scaffold(body: Text('loaded ${settings.name}')),
    );
  }
}

void main() {
  group('M23.1 MicroBoundary resilience & localization', () {
    testWidgets('respects ambient RTL Directionality and FacetdLocalizations', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            _SpanishDelegate(),
            DefaultWidgetsLocalizations.delegate,
            DefaultMaterialLocalizations.delegate,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MicroBoundary(
              scope: scope,
              child: const _AlwaysThrows(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Esta sección dejó de funcionar'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      final titleContext = tester.element(
        find.text('Esta sección dejó de funcionar'),
      );
      expect(Directionality.of(titleContext), TextDirection.rtl);
    });

    testWidgets('enforces maxRetries circuit breaker and supports onDismiss', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      var dismissed = false;
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [FacetdLocalizations.delegate],
          home: MicroBoundary(
            scope: scope,
            maxRetries: 2,
            onDismiss: () => dismissed = true,
            child: const _AlwaysThrows(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.text('Retry'), findsNothing);
      expect(
        find.text(const FacetdLocalizations().faultRetriesExhausted),
        findsOneWidget,
      );

      await tester.tap(find.text('Dismiss'));
      expect(dismissed, isTrue);
    });

    testWidgets('resetScopeOnRetry disposes and recreates scope on retry', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final parentScope = DefaultMicroScope(bus: bus);
      final seenScopes = <MicroScope>[];
      var shouldThrow = true;
      addTearDown(() async {
        await parentScope.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary(
            scope: parentScope,
            resetScopeOnRetry: true,
            child: Builder(
              builder: (context) {
                seenScopes.add(MicroScopeProvider.of(context));
                if (shouldThrow) {
                  shouldThrow = false;
                  throw StateError('transient');
                }
                return const Text('recovered');
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(seenScopes, hasLength(1));

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(find.text('recovered'), findsOneWidget);
      expect(seenScopes, hasLength(2));
      expect(seenScopes[0].isDisposed, isTrue);
      expect(identical(seenScopes[0], seenScopes[1]), isFalse);
    });

    testWidgets('MicroBoundary.runGuarded captures async callback faults', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary(
            scope: scope,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  unawaited(
                    MicroBoundary.runGuarded(context, () async {
                      throw StateError('async boom');
                    }),
                  );
                },
                child: const Text('Trigger async'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger async'));
      await tester.pump();
      await tester.pump();

      expect(find.text('This section stopped working'), findsOneWidget);
      expect(find.textContaining('async boom'), findsOneWidget);
    });
  });

  group('M23.2 Loader timeout, grace delay, countdown & focus/semantics', () {
    test('RuntimeFacetdLoader enforces per-attempt timeout and retries', () {
      fakeAsync((async) {
        final clock = runtime.FakeFacetdClock(DateTime.utc(2026));
        var attempts = 0;
        final loader = runtime.RuntimeFacetdLoader<String>(
          clock: clock,
          attemptTimeout: const Duration(milliseconds: 500),
          backoff: const [Duration(milliseconds: 200)],
          maxAttempts: 2,
          ensureLoaded: (id) {
            attempts++;
            if (attempts == 1) {
              return Completer<String>().future; // stalls forever
            }
            return Future<String>.value('ok');
          },
        );

        final loadFuture = loader.load('slow');
        var completed = false;
        unawaited(loadFuture.then((_) => completed = true));
        async.flushMicrotasks();
        expect(attempts, 1);

        // Trigger timeout at 500ms
        async.elapse(const Duration(milliseconds: 500));
        expect(loader.stateOf('slow').value, isA<runtime.FacetdLoadFailed>());
        final failed = loader.stateOf('slow').value as runtime.FacetdLoadFailed;
        expect(failed.error, isA<TimeoutException>());

        // Elapse backoff 200ms -> 2nd attempt succeeds
        async.elapse(const Duration(milliseconds: 200));
        expect(attempts, 2);
        expect(loader.stateOf('slow').value, isA<runtime.FacetdLoaded<String>>());
        expect(completed, isTrue);
        loader.dispose();
      });
    });

    test(
      'RuntimeFacetdLoader late-settling stale attempt does not cancel active attempt timeout',
      () {
        fakeAsync((async) {
          final clock = runtime.FakeFacetdClock(DateTime.utc(2026));
          final firstAttempt = Completer<String>();
          final secondAttempt = Completer<String>();
          var attempts = 0;
          final loader = runtime.RuntimeFacetdLoader<String>(
            clock: clock,
            attemptTimeout: const Duration(milliseconds: 500),
            backoff: const [Duration(milliseconds: 100)],
            maxAttempts: 2,
            ensureLoaded: (id) {
              attempts++;
              return attempts == 1 ? firstAttempt.future : secondAttempt.future;
            },
          );

          Object? finalError;
          unawaited(
            loader.load('racy').then(
              (_) {},
              onError: (Object error, StackTrace _) => finalError = error,
            ),
          );
          async.flushMicrotasks();
          expect(attempts, 1);

          // Attempt 1 times out at 500ms, then backoff finishes at 600ms -> Attempt 2 starts
          async.elapse(const Duration(milliseconds: 600));
          expect(attempts, 2);

          // Stale attempt 1 settles while attempt 2 is in flight
          firstAttempt.complete('stale');
          async.flushMicrotasks();

          // Attempt 2's 500ms timeout must STILL fire and exhaust the loader
          async.elapse(const Duration(milliseconds: 500));
          expect(finalError, isA<TimeoutException>());
          expect(async.pendingTimers, isEmpty);
          loader.dispose();
        });
      },
    );

    test(
      'RuntimeFacetdLoader does not leak attempt timer when ensureLoaded throws synchronously',
      () {
        fakeAsync((async) {
          final clock = runtime.FakeFacetdClock(DateTime.utc(2026));
          final loader = runtime.RuntimeFacetdLoader<String>(
            clock: clock,
            attemptTimeout: const Duration(seconds: 5),
            maxAttempts: 1,
            ensureLoaded: (id) => throw StateError('sync boom'),
          );

          Object? finalError;
          unawaited(
            loader.load('sync').then(
              (_) {},
              onError: (Object error, StackTrace _) => finalError = error,
            ),
          );
          async.flushMicrotasks();
          expect(finalError, isA<StateError>());
          expect(async.pendingTimers, isEmpty);
          loader.dispose();
        });
      },
    );

    testWidgets('graceDelay suppresses spinner flash on fast loads', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final completer = Completer<void>();
      final app = MicroApp(
        bus: bus,
        graceDelay: const Duration(milliseconds: 150),
        host: const FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_shop',
              parent: 'home',
              addressId: 'shop.entry',
            ),
          ],
        ),
        modules: const [
          FacetdGraphDescriptor(
            mfeId: 'shop',
            moduleUri: 'package:shop/shop.dart',
            nodes: [
              PageNodeSpec(id: 'browse', segments: [LiteralSegment('shop')]),
            ],
          ),
        ],
        addressBindings: const {'shop.entry': 'shop'},
        hostBuilders: {'home': (_, _) => const Text('home')},
        loaders: {'shop': () => completer.future},
        moduleBuilders: {'shop': (_) => _StubMod()},
      );
      final config = MicroRouterConfig(
        registry: app.registry,
        initialRoute: '/shop',
      );
      addTearDown(() async {
        config.dispose();
        await app.registry.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pump();
      // Within 150ms grace window, no spinner should flash
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // After 150ms grace delay, spinner appears
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Complete load -> liveRegion announcement and content rendered
      completer.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('loaded /shop'), findsOneWidget);
      expect(
        find.bySemanticsLabel(const FacetdLocalizations().routeLoadedAnnouncement),
        findsOneWidget,
      );
    });

    testWidgets('FacetdRetryPage shows live countdown, Retry now, and Back', (
      tester,
    ) async {
      final clock = runtime.FakeFacetdClock(DateTime.utc(2026, 1, 1, 0, 0, 0));
      var retried = false;
      var backed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: FacetdRetryPage(
            mfeId: 'shop',
            error: StateError('offline'),
            nextRetryAt: DateTime.utc(2026, 1, 1, 0, 0, 5),
            exhausted: false,
            clock: clock,
            onRetry: () => retried = true,
            onBack: () => backed = true,
          ),
        ),
      );

      expect(find.text('Retrying in 5s…'), findsOneWidget);
      expect(find.text('Retry now'), findsOneWidget);
      expect(find.text('Go back'), findsOneWidget);

      await tester.tap(find.text('Retry now'));
      expect(retried, isTrue);

      await tester.tap(find.text('Go back'));
      expect(backed, isTrue);
    });
  });
}
