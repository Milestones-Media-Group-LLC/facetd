import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_runtime/facetd_runtime.dart' show FakeFacetdClock;

final class _AdminIntent implements MicroIntent {
  const _AdminIntent();
}

final class _AdminResult implements MicroResult {
  const _AdminResult();
}

class _BuilderOnlyModule extends MicroAppModule {
  _BuilderOnlyModule(this.scope, {required this.routeBuilders});

  final MicroScope scope;
  final Map<String, MicroRouteBuilder> routeBuilders;

  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Map<String, MicroRouteBuilder> get builders => routeBuilders;
}

class _StatefulCounter extends StatefulWidget {
  final String label;
  const _StatefulCounter(this.label);

  @override
  State<_StatefulCounter> createState() => _StatefulCounterState();
}

class _StatefulCounterState extends State<_StatefulCounter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${widget.label}:$_count'),
        TextButton(
          onPressed: () => setState(() => _count++),
          child: Text('inc-${widget.label}'),
        ),
      ],
    );
  }
}

void main() {
  group('Deliverable 1: Direct NodeKey dispatch & non-root mounts', () {
    testWidgets(
      'non-root mount /shop/checkout/:cartId?fault=true dispatches by nodeId, '
      'merges params with path winning over query, and caches builder across rebuilds',
      (tester) async {
        final bus = MicroContractBus();
        var builderInvocations = 0;
        final createdScopes = <MicroScope>[];
        Map<String, Object?>? capturedParams;

        const checkoutDescriptor = FacetdGraphDescriptor(
          mfeId: 'checkout',
          moduleUri: 'package:checkout_mfe/checkout.dart',
          nodes: [
            PageNodeSpec(
              id: 'cart',
              segments: [LiteralSegment('checkout'), ParamSegment('cartId')],
              transition: MicroTransition.fade,
            ),
          ],
        );
        const hostDescriptor = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            GroupNodeSpec(id: 'shop_group', segments: [LiteralSegment('shop')]),
            MountNodeSpec(
              id: 'mount_checkout',
              parent: 'shop_group',
              addressId: 'checkout.cart',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDescriptor,
          modules: const [checkoutDescriptor],
          addressBindings: const {'checkout.cart': 'checkout'},
          hostBuilders: {'home': (context, params) => const Text('Home')},
          loaders: {'checkout': () async {}},
          moduleBuilders: {
            'checkout': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'cart': (context, params) {
                  builderInvocations++;
                  capturedParams = params;
                  final child = scope.createChildScope();
                  createdScopes.add(child);
                  return MicroBoundary(
                    scope: child,
                    child: Scaffold(
                      body: Text(
                        'cart=${params['cartId']} fault=${params['fault']}',
                      ),
                    ),
                  );
                },
              },
            ),
          },
        );
        final config = MicroRouterConfig(
          registry: app.registry,
          initialRoute: '/shop/checkout/c-42?fault=true&cartId=spoofed',
        );
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        expect(find.text('cart=c-42 fault=true'), findsOneWidget);
        expect(find.text('Route not found'), findsNothing);
        expect(capturedParams, {'cartId': 'c-42', 'fault': 'true'});
        expect(builderInvocations, 1);
        expect(createdScopes, hasLength(1));

        // Verify transition is applied via MicroPage.
        final route = ModalRoute.of(
          tester.element(find.text('cart=c-42 fault=true')),
        )!;
        expect(route.settings, isA<MicroPage<Object?>>());
        expect(
          (route.settings as MicroPage<Object?>).transition,
          MicroTransition.fade,
        );

        // Trigger a rebuild of the router tree; builder must NOT be re-invoked.
        config.delegate.notifyListeners();
        await tester.pump();
        expect(builderInvocations, 1);
        expect(createdScopes, hasLength(1));
      },
    );

    testWidgets(
      'follows RedirectTo chains and enforces ACL + MicroPage transition on host pages',
      (tester) async {
        final bus = MicroContractBus();
        final grants = CapabilityGrantController();
        const hostDescriptor = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            RedirectNodeSpec(
              id: 'legacy_settings',
              segments: [LiteralSegment('old-settings')],
              toNodeId: 'settings',
            ),
            PageNodeSpec(
              id: 'settings',
              segments: [LiteralSegment('settings')],
              requiredCaps: {'settings.view'},
              transition: MicroTransition.modal,
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDescriptor,
          modules: const [],
          addressBindings: const {},
          grantController: grants,
          hostBuilders: {
            'home': (context, params) => const Text('Host Home'),
            'settings': (context, params) => const Text('Host Settings'),
          },
          loaders: const {},
          moduleBuilders: const {},
        );
        final delegate = MicroRouterDelegate(registry: app.registry);
        addTearDown(() async {
          delegate.dispose();
          grants.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
        await tester.pumpAndSettle();

        // Push redirecting route while lacking required capability -> denied!
        unawaited(delegate.push<void>('/old-settings'));
        await tester.pumpAndSettle();
        expect(find.text('Access denied: settings.view'), findsOneWidget);

        // Grant capability -> reactive reconciliation switches to live host page with modal transition!
        grants.grant('settings.view');
        await tester.pumpAndSettle();
        expect(find.text('Host Settings'), findsOneWidget);
        final route = ModalRoute.of(
          tester.element(find.text('Host Settings')),
        )!;
        expect(route.settings, isA<MicroPage<Object?>>());
        expect(
          (route.settings as MicroPage<Object?>).transition,
          MicroTransition.modal,
        );
        expect((route as PageRoute<Object?>).fullscreenDialog, isTrue);
      },
    );
  });

  group('Deliverable 2: Host-root isolation & mount maskCaps/deniedCaps', () {
    testWidgets('raw MFE root cannot bypass host mount or ACLs', (
      tester,
    ) async {
      final bus = MicroContractBus();
      const adminMfe = FacetdGraphDescriptor(
        mfeId: 'admin',
        moduleUri: 'package:admin/admin.dart',
        nodes: [
          PageNodeSpec(
            id: 'panel',
            segments: [LiteralSegment('panel')],
            requiredCaps: {'admin'},
          ),
        ],
      );
      const host = FacetdGraphDescriptor(
        mfeId: 'host',
        moduleUri: 'package:host/app.dart',
        nodes: [
          PageNodeSpec(id: 'home', segments: []),
          GroupNodeSpec(id: 'portal', segments: [LiteralSegment('portal')]),
          MountNodeSpec(
            id: 'mount_admin',
            parent: 'portal',
            addressId: 'admin.panel',
          ),
        ],
      );
      final app = MicroApp(
        bus: bus,
        host: host,
        modules: const [adminMfe],
        addressBindings: const {'admin.panel': 'admin'},
        rootGrants: const {'admin'},
        hostBuilders: {'home': (context, params) => const Text('Home')},
        loaders: {'admin': () async {}},
        moduleBuilders: {
          'admin': (scope) => _BuilderOnlyModule(
            scope,
            routeBuilders: {
              'panel': (context, params) => const Text('Admin Panel'),
            },
          ),
        },
      );
      final config = MicroRouterConfig(
        registry: app.registry,
        initialRoute: '/panel',
      );
      addTearDown(() async {
        config.dispose();
        await app.registry.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pumpAndSettle();

      // /panel is the raw MFE root, NOT mounted at /panel on host -> must 404 and not load!
      expect(find.text('Route not found'), findsWidgets);
      expect(app.registry.isLoaded('admin'), isFalse);

      // Mounted path /portal/panel works!
      config.delegate.go('/portal/panel');
      await tester.pumpAndSettle();
      expect(find.text('Admin Panel'), findsOneWidget);
      expect(app.registry.isLoaded('admin'), isTrue);
    });

    testWidgets(
      'mountMaskCaps and mountDeniedCaps block access before loading MFE',
      (tester) async {
        final bus = MicroContractBus();
        const shopMfe = FacetdGraphDescriptor(
          mfeId: 'shop',
          moduleUri: 'package:shop/shop.dart',
          nodes: [
            PageNodeSpec(
              id: 'vip',
              segments: [LiteralSegment('vip')],
              requiredCaps: {'vip'},
            ),
          ],
        );
        const host = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            GroupNodeSpec(id: 'masked', segments: [LiteralSegment('masked')]),
            MountNodeSpec(
              id: 'mount_masked',
              parent: 'masked',
              addressId: 'shop.vip',
            ),
            GroupNodeSpec(id: 'denied', segments: [LiteralSegment('denied')]),
            MountNodeSpec(
              id: 'mount_denied',
              parent: 'denied',
              addressId: 'shop.vip',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: host,
          modules: const [shopMfe],
          addressBindings: const {'shop.vip': 'shop'},
          rootGrants: const {'vip', 'audit'},
          mountMaskCaps: {
            const NodeKey('', 'mount_masked'): {'vip'},
          },
          mountDeniedCaps: {
            const NodeKey('', 'mount_denied'): {'audit'},
          },
          hostBuilders: {'home': (context, params) => const Text('Home')},
          loaders: {'shop': () async {}},
          moduleBuilders: {
            'shop': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {'vip': (context, params) => const Text('VIP')},
            ),
          },
        );
        final delegate = MicroRouterDelegate(registry: app.registry);
        addTearDown(() async {
          delegate.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
        await tester.pumpAndSettle();

        delegate.go('/masked/vip');
        await tester.pumpAndSettle();
        expect(find.text('Access denied: vip'), findsOneWidget);
        expect(app.registry.isLoaded('shop'), isFalse);

        delegate.go('/denied/vip');
        await tester.pumpAndSettle();
        expect(find.text('Access denied: audit'), findsOneWidget);
        expect(app.registry.isLoaded('shop'), isFalse);
      },
    );
  });

  group(
    'Deliverable 3: CapabilityGrantController, strategies & bus interceptor',
    () {
      test(
        'CapabilityGrantController mutates grants and notifies listeners',
        () {
          final controller = CapabilityGrantController(
            const CapabilityGrants({'a'}),
          );
          addTearDown(controller.dispose);
          var notifications = 0;
          controller.addListener(() => notifications++);

          controller.grant('b');
          expect(controller.value.caps, {'a', 'b'});
          expect(notifications, 1);

          controller.grant('b'); // no-op
          expect(notifications, 1);

          controller.deny('b');
          expect(controller.value.denied, {'b'});
          expect(notifications, 2);

          controller.allow('b');
          expect(controller.value.denied, isEmpty);
          expect(notifications, 3);

          controller.revoke('a');
          expect(controller.value.caps, {'b'});
          expect(notifications, 4);

          controller.update(const CapabilityGrants({'x'}, denied: {'y'}));
          expect(controller.value.caps, {'x'});
          expect(controller.value.denied, {'y'});
          expect(notifications, 5);
        },
      );

      test(
        'CapabilityBusInterceptor blocks unauthorized intents with StateError',
        () async {
          final controller = CapabilityGrantController();
          final bus = MicroContractBus(
            interceptors: [
              CapabilityBusInterceptor(
                controller: controller,
                requiredCaps: {
                  _AdminIntent: const {'admin'},
                },
              ),
            ],
          );
          addTearDown(() {
            controller.dispose();
            bus.dispose();
          });

          bus.registerIntentHandler<_AdminIntent, _AdminResult>(
            (_) async => const MicroCompleted(_AdminResult()),
          );

          // Missing capability -> throws StateError.
          await expectLater(
            () =>
                bus.dispatch<_AdminIntent, _AdminResult>(const _AdminIntent()),
            throwsStateError,
          );

          // Granted -> succeeds.
          controller.grant('admin');
          final res = await bus.dispatch<_AdminIntent, _AdminResult>(
            const _AdminIntent(),
          );
          expect(res, isA<MicroCompleted<_AdminResult>>());

          // Explicitly denied -> throws StateError even though still in caps.
          controller.deny('admin');
          await expectLater(
            () =>
                bus.dispatch<_AdminIntent, _AdminResult>(const _AdminIntent()),
            throwsStateError,
          );
        },
      );

      testWidgets(
        'PreserveInPlace replaces only denied pages and disposes their child scope',
        (tester) async {
          final bus = MicroContractBus();
          final controller = CapabilityGrantController(
            const CapabilityGrants({'browse', 'vip'}),
          );
          final disposed = <String>[];

          const shopMfe = FacetdGraphDescriptor(
            mfeId: 'shop',
            moduleUri: 'package:shop/shop.dart',
            nodes: [
              PageNodeSpec(
                id: 'browse',
                segments: [LiteralSegment('shop')],
                requiredCaps: {'browse'},
              ),
              PageNodeSpec(
                id: 'vip',
                parent: 'browse',
                segments: [LiteralSegment('vip')],
                requiredCaps: {'vip'},
              ),
            ],
          );
          const host = FacetdGraphDescriptor(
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
          );

          final app = MicroApp(
            bus: bus,
            host: host,
            modules: const [shopMfe],
            addressBindings: const {'shop.entry': 'shop'},
            grantController: controller,
            revocationStrategy: const PreserveInPlace(),
            hostBuilders: {'home': (context, params) => const Text('Home')},
            loaders: {'shop': () async {}},
            moduleBuilders: {
              'shop': (scope) => _BuilderOnlyModule(
                scope,
                routeBuilders: {
                  'browse': (context, params) {
                    final child = scope.createChildScope()
                      ..onDispose(() => disposed.add('browse'));
                    return MicroBoundary(
                      scope: child,
                      child: const Text('Browse'),
                    );
                  },
                  'vip': (context, params) {
                    final child = scope.createChildScope()
                      ..onDispose(() => disposed.add('vip'));
                    return MicroBoundary(
                      scope: child,
                      child: const Text('VIP'),
                    );
                  },
                },
              ),
            },
          );
          final config = MicroRouterConfig(
            registry: app.registry,
            initialRoute: '/shop/vip',
          );
          addTearDown(() async {
            config.dispose();
            controller.dispose();
            await app.registry.dispose();
            bus.dispose();
          });

          await tester.pumpWidget(MaterialApp.router(routerConfig: config));
          await tester.pumpAndSettle();
          expect(find.text('VIP'), findsOneWidget);

          final navBefore = tester
              .widgetList<Navigator>(find.byType(Navigator))
              .firstWhere((n) => n.pages.length == 3);
          final homePageBefore = navBefore.pages[0];
          final browsePageBefore = navBefore.pages[1];

          controller.revoke('vip');
          await tester.pumpAndSettle();

          expect(find.text('Access denied: vip'), findsOneWidget);
          expect(config.delegate.stack.map((e) => e.location), [
            '/',
            '/shop',
            '/shop/vip',
          ]);
          expect(disposed, ['vip']);

          final navAfter = tester
              .widgetList<Navigator>(find.byType(Navigator))
              .firstWhere((n) => n.pages.length == 3);
          expect(identical(navAfter.pages[0], homePageBefore), isTrue);
          expect(identical(navAfter.pages[1], browsePageBefore), isTrue);
        },
      );

      testWidgets(
        'TruncateToAllowed truncates stack to deepest allowed prefix and never empties pages',
        (tester) async {
          final bus = MicroContractBus();
          final controller = CapabilityGrantController(
            const CapabilityGrants({'browse', 'vip'}),
          );
          const shopMfe = FacetdGraphDescriptor(
            mfeId: 'shop',
            moduleUri: 'package:shop/shop.dart',
            nodes: [
              PageNodeSpec(
                id: 'browse',
                segments: [LiteralSegment('shop')],
                requiredCaps: {'browse'},
              ),
              PageNodeSpec(
                id: 'vip',
                parent: 'browse',
                segments: [LiteralSegment('vip')],
                requiredCaps: {'vip'},
              ),
            ],
          );
          const host = FacetdGraphDescriptor(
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
          );
          final app = MicroApp(
            bus: bus,
            host: host,
            modules: const [shopMfe],
            addressBindings: const {'shop.entry': 'shop'},
            grantController: controller,
            revocationStrategy: const TruncateToAllowed(),
            hostBuilders: {'home': (context, params) => const Text('Home')},
            loaders: {'shop': () async {}},
            moduleBuilders: {
              'shop': (scope) => _BuilderOnlyModule(
                scope,
                routeBuilders: {
                  'browse': (context, params) => const Text('Browse'),
                  'vip': (context, params) => const Text('VIP'),
                },
              ),
            },
          );
          final config = MicroRouterConfig(
            registry: app.registry,
            initialRoute: '/shop/vip',
          );
          addTearDown(() async {
            config.dispose();
            controller.dispose();
            await app.registry.dispose();
            bus.dispose();
          });

          await tester.pumpWidget(MaterialApp.router(routerConfig: config));
          await tester.pumpAndSettle();
          expect(find.text('VIP'), findsOneWidget);

          controller.revoke('vip');
          await tester.pumpAndSettle();
          expect(config.delegate.stack.map((e) => e.location), ['/', '/shop']);
          expect(find.text('Browse'), findsOneWidget);

          controller.revoke('browse');
          await tester.pumpAndSettle();
          expect(config.delegate.stack.map((e) => e.location), ['/']);
          expect(find.text('Home'), findsOneWidget);
        },
      );

      testWidgets(
        'TruncateWithDenialPage truncates above first denied entry and shows denial page',
        (tester) async {
          final bus = MicroContractBus();
          final controller = CapabilityGrantController(
            const CapabilityGrants({'browse', 'vip'}),
          );
          const shopMfe = FacetdGraphDescriptor(
            mfeId: 'shop',
            moduleUri: 'package:shop/shop.dart',
            nodes: [
              PageNodeSpec(
                id: 'browse',
                segments: [LiteralSegment('shop')],
                requiredCaps: {'browse'},
              ),
              PageNodeSpec(
                id: 'vip',
                parent: 'browse',
                segments: [LiteralSegment('vip')],
                requiredCaps: {'vip'},
              ),
            ],
          );
          const host = FacetdGraphDescriptor(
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
          );
          final app = MicroApp(
            bus: bus,
            host: host,
            modules: const [shopMfe],
            addressBindings: const {'shop.entry': 'shop'},
            grantController: controller,
            revocationStrategy: const TruncateWithDenialPage(),
            hostBuilders: {'home': (context, params) => const Text('Home')},
            loaders: {'shop': () async {}},
            moduleBuilders: {
              'shop': (scope) => _BuilderOnlyModule(
                scope,
                routeBuilders: {
                  'browse': (context, params) => const Text('Browse'),
                  'vip': (context, params) => const Text('VIP'),
                },
              ),
            },
          );
          final config = MicroRouterConfig(
            registry: app.registry,
            initialRoute: '/shop/vip',
          );
          addTearDown(() async {
            config.dispose();
            controller.dispose();
            await app.registry.dispose();
            bus.dispose();
          });

          await tester.pumpWidget(MaterialApp.router(routerConfig: config));
          await tester.pumpAndSettle();
          expect(find.text('VIP'), findsOneWidget);

          // Revoke 'browse' -> both /shop and /shop/vip are denied; stack truncates to ['/', '/shop'] with denial page.
          controller.revoke('browse');
          await tester.pumpAndSettle();
          expect(config.delegate.stack.map((e) => e.location), ['/', '/shop']);
          expect(find.text('Access denied: browse'), findsOneWidget);
        },
      );
    },
  );

  group(
    'Deliverable 4: Persistent ShellNavigator & inner-first back unwinding',
    () {
      testWidgets(
        'groups consecutive shell entries into one outer page, keeps state alive, '
        'and unwinds inner shell stack first on pop and popRoute',
        (tester) async {
          final bus = MicroContractBus();
          const host = FacetdGraphDescriptor(
            mfeId: 'host',
            moduleUri: 'package:host/app.dart',
            nodes: [
              PageNodeSpec(id: 'home', segments: []),
              ShellNodeSpec(
                id: 'workspace_shell',
                parent: 'home',
                segments: [LiteralSegment('ws')],
              ),
              PageNodeSpec(
                id: 'ws_a',
                parent: 'workspace_shell',
                segments: [LiteralSegment('a')],
              ),
              PageNodeSpec(
                id: 'ws_b',
                parent: 'workspace_shell',
                segments: [LiteralSegment('b')],
              ),
            ],
          );
          final app = MicroApp(
            bus: bus,
            host: host,
            modules: const [],
            addressBindings: const {},
            hostBuilders: {
              'home': (context, params) => const Scaffold(body: Text('Home')),
              'ws_a': (context, params) =>
                  const Scaffold(body: _StatefulCounter('A')),
              'ws_b': (context, params) =>
                  const Scaffold(body: _StatefulCounter('B')),
            },
            loaders: const {},
            moduleBuilders: const {},
          );
          final delegate = MicroRouterDelegate(registry: app.registry);
          addTearDown(() async {
            delegate.dispose();
            await app.registry.dispose();
            bus.dispose();
          });

          await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
          await tester.pumpAndSettle();
          expect(find.text('Home'), findsOneWidget);

          // Push first shell page and increment its counter.
          final resA = delegate.push<String>('/ws/a');
          await tester.pumpAndSettle();
          expect(find.text('A:0'), findsOneWidget);
          await tester.tap(find.text('inc-A'));
          await tester.pump();
          expect(find.text('A:1'), findsOneWidget);

          // Push second shell page under the same ShellNodeSpec.
          final resB = delegate.push<String>('/ws/b');
          await tester.pumpAndSettle();
          expect(find.text('B:0'), findsOneWidget);

          // Outer navigator has 2 pages: [home, shell outer page].
          final outerNav = tester.widget<Navigator>(
            find.byKey(delegate.navigatorKey),
          );
          expect(outerNav.pages, hasLength(2));
          expect(
            outerNav.pages.last.key,
            const ValueKey<String>('shell::workspace_shell'),
          );

          // Pop unwinds inner shell page B first and returns its pop result,
          // revealing A with its preserved state (A:1)!
          expect(delegate.pop('done-b'), isTrue);
          await tester.pumpAndSettle();
          expect(await resB, 'done-b');
          expect(find.text('A:1'), findsOneWidget);
          expect(delegate.stack.map((e) => e.location), ['/', '/ws/a']);

          // Push B again and unwind via popRoute() (system back button).
          unawaited(delegate.push<void>('/ws/b'));
          await tester.pumpAndSettle();
          expect(find.text('B:0'), findsOneWidget);
          expect(await delegate.popRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.text('A:1'), findsOneWidget);

          // Popping the last page in the shell exits the shell back to Home.
          expect(delegate.pop('done-a'), isTrue);
          await tester.pumpAndSettle();
          expect(await resA, 'done-a');
          expect(find.text('Home'), findsOneWidget);
          expect(delegate.stack.map((e) => e.location), ['/']);
        },
      );
    },
  );

  group('Deliverable 5: Preemptible retryNow() + parallel deep-link & prefetchNear', () {
    test('FacetdLoader.retryNow immediately wakes an armed backoff wait', () {
      fakeAsync((async) {
        final bus = MicroContractBus();
        final registry = MicroFederationRegistry(bus: bus);
        final clock = FakeFacetdClock(DateTime.utc(2026));
        var calls = 0;

        registry.registerBundle(
          FacetdBundleRegistration(
            id: 'shop',
            loadLibrary: () async {
              calls++;
              if (calls == 1) throw StateError('transient');
            },
            builder: (scope) => _BuilderOnlyModule(scope, routeBuilders: {}),
          ),
        );

        final loader = FacetdLoader(
          ensureLoaded: registry.ensureLoaded,
          clock: clock,
          backoff: const <Duration>[Duration(seconds: 10)],
          maxAttempts: 3,
        );
        addTearDown(() async {
          loader.dispose();
          await registry.dispose();
          bus.dispose();
        });

        final loadFuture = loader.load('shop');
        async.flushMicrotasks();
        expect(calls, 1);
        expect(loader.autoRetryPending('shop'), isTrue);
        expect(registry.isLoaded('shop'), isFalse);

        // Without elapsing the 10s backoff, retryNow wakes the wait immediately!
        var completed = false;
        loader.retryNow('shop').then((_) => completed = true);
        loadFuture.ignore();
        async.flushMicrotasks();

        expect(calls, 2);
        expect(completed, isTrue);
        expect(registry.isLoaded('shop'), isTrue);
      });
    });

    test(
      'urgent onDemand load preempts an armed prefetchWhenIdle backoff wait',
      () {
        fakeAsync((async) {
          final bus = MicroContractBus();
          final registry = MicroFederationRegistry(bus: bus);
          final clock = FakeFacetdClock(DateTime.utc(2026));
          var calls = 0;

          registry.registerBundle(
            FacetdBundleRegistration(
              id: 'shop',
              loadLibrary: () async {
                calls++;
                if (calls == 1) throw StateError('prefetch hiccup');
              },
              builder: (scope) => _BuilderOnlyModule(scope, routeBuilders: {}),
            ),
          );

          final loader = FacetdLoader(
            ensureLoaded: registry.ensureLoaded,
            clock: clock,
            backoff: const <Duration>[Duration(seconds: 30)],
            maxAttempts: 3,
          );
          addTearDown(() async {
            loader.dispose();
            await registry.dispose();
            bus.dispose();
          });

          loader
              .load('shop', policy: FacetdLoadPolicy.prefetchWhenIdle)
              .ignore();
          async.elapse(Duration.zero);
          async.flushMicrotasks();
          expect(calls, 1);
          expect(loader.autoRetryPending('shop'), isTrue);

          // Urgent onDemand load wakes the prefetch backoff immediately!
          var loaded = false;
          loader.load('shop', policy: FacetdLoadPolicy.onDemand).then((_) {
            loaded = true;
          });
          async.flushMicrotasks();

          expect(calls, 2);
          expect(loaded, isTrue);
          expect(registry.isLoaded('shop'), isTrue);
        });
      },
    );

    testWidgets(
      'deep link fires parallel eager loads for stack MFEs and prefetches '
      'ACL-permitted 1-hop targets while skipping denied/guarded MFEs',
      (tester) async {
        final bus = MicroContractBus();
        final startedLoads = <String>[];
        final catalogGate = Completer<void>();
        final checkoutGate = Completer<void>();

        const catalogMfe = FacetdGraphDescriptor(
          mfeId: 'catalog',
          moduleUri: 'package:catalog/catalog.dart',
          nodes: [
            PageNodeSpec(
              id: 'catalog_root',
              segments: [LiteralSegment('catalog')],
            ),
            MountNodeSpec(
              id: 'mount_checkout',
              parent: 'catalog_root',
              addressId: 'checkout.entry',
            ),
            MountNodeSpec(
              id: 'mount_receipt',
              parent: 'catalog_root',
              addressId: 'receipt.entry',
            ),
            MountNodeSpec(
              id: 'mount_secret',
              parent: 'catalog_root',
              addressId: 'secret.entry',
            ),
            MountNodeSpec(
              id: 'mount_guarded',
              parent: 'catalog_root',
              addressId: 'guarded.entry',
            ),
          ],
        );
        const checkoutMfe = FacetdGraphDescriptor(
          mfeId: 'checkout',
          moduleUri: 'package:checkout/checkout.dart',
          nodes: [
            PageNodeSpec(
              id: 'checkout_root',
              segments: [LiteralSegment('checkout')],
            ),
          ],
        );
        const receiptMfe = FacetdGraphDescriptor(
          mfeId: 'receipt',
          moduleUri: 'package:receipt/receipt.dart',
          nodes: [
            PageNodeSpec(
              id: 'receipt_root',
              segments: [LiteralSegment('receipt')],
            ),
          ],
        );
        const secretMfe = FacetdGraphDescriptor(
          mfeId: 'secret',
          moduleUri: 'package:secret/secret.dart',
          nodes: [
            PageNodeSpec(
              id: 'secret_root',
              segments: [LiteralSegment('secret')],
              requiredCaps: {'top_secret'},
            ),
          ],
        );
        const guardedMfe = FacetdGraphDescriptor(
          mfeId: 'guarded',
          moduleUri: 'package:guarded/guarded.dart',
          nodes: [
            PageNodeSpec(
              id: 'guarded_root',
              segments: [LiteralSegment('guarded')],
            ),
          ],
        );
        const host = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_catalog',
              parent: 'home',
              addressId: 'catalog.entry',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: host,
          modules: const [
            catalogMfe,
            checkoutMfe,
            receiptMfe,
            secretMfe,
            guardedMfe,
          ],
          addressBindings: const {
            'catalog.entry': 'catalog',
            'checkout.entry': 'checkout',
            'receipt.entry': 'receipt',
            'secret.entry': 'secret',
            'guarded.entry': 'guarded',
          },
          hostBuilders: {'home': (context, params) => const Text('Home')},
          guards: {
            'guarded': [CallbackRouteGuard((_) => false)],
          },
          loaders: {
            'catalog': () {
              startedLoads.add('catalog');
              return catalogGate.future;
            },
            'checkout': () {
              startedLoads.add('checkout');
              return checkoutGate.future;
            },
            'receipt': () async {
              startedLoads.add('receipt');
            },
            'secret': () async {
              startedLoads.add('secret');
            },
            'guarded': () async {
              startedLoads.add('guarded');
            },
          },
          moduleBuilders: {
            'catalog': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'catalog_root': (context, params) => const Text('Catalog'),
              },
            ),
            'checkout': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'checkout_root': (context, params) => const Text('Checkout'),
              },
            ),
            'receipt': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'receipt_root': (context, params) => const Text('Receipt'),
              },
            ),
            'secret': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'secret_root': (context, params) => const Text('Secret'),
              },
            ),
            'guarded': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'guarded_root': (context, params) => const Text('Guarded'),
              },
            ),
          },
        );
        final delegate = MicroRouterDelegate(registry: app.registry);
        addTearDown(() async {
          delegate.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
        await tester.pump();

        // Deep-link to /catalog/checkout: both catalog and checkout are on the stack!
        delegate.go('/catalog/checkout');
        await tester.pump();

        // Both stack MFEs started loading in parallel before either finished.
        expect(startedLoads, containsAll(['catalog', 'checkout']));

        catalogGate.complete();
        checkoutGate.complete();
        await tester.pumpAndSettle();

        expect(find.text('Checkout'), findsOneWidget);
        expect(app.registry.isLoaded('catalog'), isTrue);
        expect(app.registry.isLoaded('checkout'), isTrue);

        // Now go to /catalog: its 1-hop neighbors are checkout (already loaded),
        // receipt (ACL-permitted & unguarded -> prefetched!), secret (ACL-denied -> NOT loaded!),
        // guarded (sync-guard rejected -> NOT loaded!).
        delegate.go('/catalog');
        await tester.pumpAndSettle();

        expect(app.registry.isLoaded('receipt'), isTrue);
        expect(app.registry.isLoaded('secret'), isFalse);
        expect(app.registry.isLoaded('guarded'), isFalse);
        expect(startedLoads, isNot(contains('secret')));
        expect(startedLoads, isNot(contains('guarded')));
      },
    );

    testWidgets(
      'shellBuilders keep stateful chrome alive across routes, capabilityDeniedBuilder customizes ACL denial, and MicroNavigation.go/pop navigate',
      (tester) async {
        final bus = MicroContractBus();
        const shellKey = NodeKey('', 'workspace_shell');
        final grantCtrl = CapabilityGrantController(
          const CapabilityGrants({'ops.read'}, denied: {'ops.banned'}),
        );
        const host = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            ShellNodeSpec(
              id: 'workspace_shell',
              segments: [LiteralSegment('ws')],
            ),
            PageNodeSpec(
              id: 'ws_a',
              parent: 'workspace_shell',
              segments: [LiteralSegment('a')],
            ),
            PageNodeSpec(
              id: 'ws_b',
              parent: 'workspace_shell',
              segments: [LiteralSegment('b')],
              requiredCaps: {'ops.write', 'ops.banned'},
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: host,
          modules: const [],
          addressBindings: const {},
          grantController: grantCtrl,
          shellScopes: {
            shellKey: (scope) {
              scope.registerSingleton<String>('shell-scoped-token');
            },
          },
          shellBuilders: {
            'workspace_shell': (context, key, activeLocation, child) {
              final token = MicroScopeProvider.of(context).get<String>();
              return Column(
                children: [
                  Text('Shell:$activeLocation:$token'),
                  const _StatefulCounter('Chrome'),
                  TextButton(
                    onPressed: () => MicroNavigation.of(context).go('/ws/b'),
                    child: const Text('go-ws-b'),
                  ),
                  TextButton(
                    onPressed: () =>
                        MicroNavigation.of(context).push<void>('/ws/a'),
                    child: const Text('push-ws-a'),
                  ),
                  Expanded(child: child),
                ],
              );
            },
          },
          hostBuilders: {
            'home': (context, params) => const Scaffold(body: Text('Home')),
            'ws_a': (context, params) => Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    const Text('Page A'),
                    TextButton(
                      onPressed: () => MicroNavigation.of(context).pop(),
                      child: const Text('pop-here'),
                    ),
                  ],
                ),
              ),
            ),
            'ws_b': (context, params) => const Scaffold(body: Text('Page B')),
          },
          loaders: const {},
          moduleBuilders: const {},
        );
        final config = MicroRouterConfig(
          registry: app.registry,
          initialLocation: '/ws/a',
          capabilityDeniedBuilder: (context, location, missing, denied) {
            final sortedMissing = (missing.toList()..sort()).join(',');
            final sortedDenied = (denied.toList()..sort()).join(',');
            return Scaffold(
              body: Text(
                'CustomDenied:${location.path}:missing=$sortedMissing:denied=$sortedDenied',
              ),
            );
          },
        );
        addTearDown(() async {
          config.dispose();
          grantCtrl.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        expect(find.text('Shell:/ws/a:shell-scoped-token'), findsOneWidget);
        expect(find.text('Chrome:0'), findsOneWidget);
        expect(find.text('Page A'), findsOneWidget);

        // Mutate stateful shell chrome counter, then navigate via MicroNavigation.go.
        await tester.tap(find.text('inc-Chrome'));
        await tester.pump();
        expect(find.text('Chrome:1'), findsOneWidget);

        await tester.tap(find.text('go-ws-b'));
        await tester.pumpAndSettle();

        // Persistent shell chrome kept its state (Chrome:1) and shows updated activeLocation,
        // while the denied leaf renders custom capabilityDeniedBuilder UI.
        expect(find.text('Chrome:1'), findsOneWidget);
        expect(
          find.text(
            'CustomDenied:/ws/b:missing=ops.banned,ops.write:denied=ops.banned',
          ),
          findsOneWidget,
        );

        // Grant required capability and clear ban: re-evaluates in place cleanly.
        grantCtrl.update(
          const CapabilityGrants({'ops.read', 'ops.write', 'ops.banned'}),
        );
        await tester.pumpAndSettle();
        expect(find.text('Page B'), findsOneWidget);
        expect(find.text('Chrome:1'), findsOneWidget);

        // Push ws_a then pop via MicroNavigation.of(context).pop().
        await tester.tap(find.text('push-ws-a'));
        await tester.pumpAndSettle();
        expect(find.text('Page A'), findsOneWidget);

        await tester.tap(find.text('pop-here'));
        await tester.pumpAndSettle();
        expect(find.text('Page B'), findsOneWidget);
      },
    );

    testWidgets(
      'ShellNavigator avoids duplicate RestorationBucket ownership under MaterialApp.router restorationScopeId',
      (tester) async {
        final bus = MicroContractBus();
        const host = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            ShellNodeSpec(
              id: 'workspace_shell',
              segments: [LiteralSegment('ws')],
            ),
            PageNodeSpec(
              id: 'ws_a',
              parent: 'workspace_shell',
              segments: [LiteralSegment('a')],
            ),
            PageNodeSpec(
              id: 'ws_b',
              parent: 'workspace_shell',
              segments: [LiteralSegment('b')],
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: host,
          modules: const [],
          loaders: const {},
          moduleBuilders: const {},
          addressBindings: const {},
          shellBuilders: {
            'workspace_shell': (context, key, activeLocation, child) {
              return Column(
                children: [
                  Text('RestoredShell:$activeLocation'),
                  TextButton(
                    onPressed: () => MicroNavigation.of(context).go('/ws/b'),
                    child: const Text('nav-ws-b'),
                  ),
                  Expanded(child: child),
                ],
              );
            },
          },
          hostBuilders: {
            'ws_a': (context, params) =>
                const Scaffold(body: Text('Restored A')),
            'ws_b': (context, params) =>
                const Scaffold(body: Text('Restored B')),
          },
        );

        final routerConfig = MicroRouterConfig(
          registry: app.registry,
          initialLocation: '/ws/a',
          restorationScopeId: 'micro-router',
        );
        addTearDown(() {
          routerConfig.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(
          MaterialApp.router(
            restorationScopeId: 'app',
            routerConfig: routerConfig,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Restored A'), findsOneWidget);

        await tester.tap(find.text('nav-ws-b'));
        await tester.pumpAndSettle();
        expect(find.text('Restored B'), findsOneWidget);
      },
    );
  });
}
