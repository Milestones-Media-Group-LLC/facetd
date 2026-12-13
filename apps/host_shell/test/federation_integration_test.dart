import 'dart:typed_data';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:catalog_mfe/catalog_module.descriptor.g.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:checkout_mfe/checkout_module.dart' show CheckoutModule;
import 'package:checkout_mfe/checkout_module.descriptor.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:host_shell/app.host.g.dart' hide warmUpFederatedLibraries;
import 'package:host_shell/main.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_concurrency/facetd_concurrency.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

/// The dashboard hosts a perpetually repeating "60fps active" spinner, so
/// `pumpAndSettle` never settles while it is the top route. Pumping a fixed
/// budget (longer than any route transition, max 300ms) is the reliable way to
/// let navigation, deferred loading and post-frame callbacks complete.
Future<void> settle(WidgetTester tester, {int frames = 8}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Hashes on the calling isolate so the receipt pipeline is deterministic
/// under the widget tester's fake clock. The real worker pool is exercised by
/// `host_shell_test.dart` and `facetd_concurrency`'s own suite.
class _InlineIsolateManager extends IsolateManager {
  int calls = 0;

  @override
  Future<String> computeSha256Checksum(Uint8List data) {
    calls++;
    return Future<String>.value(IsolateManager.sha256HexSync(data));
  }
}

void main() {
  group('Federation Integration Test', () {
    late MicroContractBus bus;
    late MicroFederationRegistry registry;

    // Deferred bundles must be fetched once with real async: under the widget
    // tester's fake clock only the first `loadLibrary()` in an isolate
    // completes on its own. The registry's lazy bookkeeping (`ensureLoaded`,
    // `isLoaded`, `registerOnBusCount`) is still exercised per test.
    setUpAll(warmUpFederatedLibraries);

    setUp(() {
      CheckoutModule.resetTransientFaults();
      bus = MicroContractBus();
    });

    tearDown(() async {
      await registry.dispose();
      bus.dispose();
    });

    testWidgets(
      'Host shell lazy-loads checkout_mfe on intent dispatch, mounts its route and observes PaymentAuthorized',
      (tester) async {
        registry = buildHostRegistry(bus);
        final payments = <PaymentAuthorized>[];
        bus.on<PaymentAuthorized>().listen(payments.add);

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Microfrontend Showcase'), findsOneWidget);
        expect(registry.isLoaded('checkout'), isFalse);

        // Dispatching an intent owned by the (not yet loaded) checkout MFE loads it.
        final dispatchBtn = find.text('Dispatch Checkout Intent');
        await tester.ensureVisible(dispatchBtn);
        await tester.tap(dispatchBtn);
        await settle(tester);

        expect(registry.isLoaded('checkout'), isTrue);
        expect(registry.registerOnBusCount('checkout'), 1);
        expect(
          find.textContaining(
            'Intent Resolved: CartModifiedResult(cart_premium_99)',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('StartCheckoutIntent dispatched'),
          findsOneWidget,
        );

        // Navigate to the federated route (already loaded → synchronous federation route).
        final mountBtn = find.text('Mount MFE Route');
        await tester.ensureVisible(mountBtn);
        await tester.tap(mountBtn);
        await settle(tester);

        expect(find.text('Checkout MFE'), findsOneWidget);
        expect(find.text('Cart Identifier: cart_premium_99'), findsOneWidget);
        expect(find.text('Authorize Payment (\$173.42)'), findsOneWidget);

        await tester.tap(find.text('Authorize Payment (\$173.42)'));
        await settle(tester);

        // Popped back to Host Shell with the payment broadcast on the bus.
        expect(find.text('Microfrontend Showcase'), findsOneWidget);
        expect(payments, hasLength(1));
        expect(
          payments.single.transactionId,
          startsWith('tx_cart_premium_99_'),
        );
        expect(registry.registerOnBusCount('checkout'), 1);
      },
    );

    testWidgets(
      'Simulated transient MFE fault is isolated by MicroBoundary and recovers via Retry',
      (tester) async {
        registry = buildHostRegistry(bus);

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));

        final faultBtn = find.text('Simulate Transient Fault');
        await tester.ensureVisible(faultBtn);
        await tester.tap(faultBtn);
        await settle(tester);

        // MicroBoundary caught the exception and rendered the fallback card.
        expect(find.text('This section stopped working'), findsOneWidget);
        expect(
          find.textContaining('Simulated Checkout MFE Subtree Fault'),
          findsOneWidget,
        );
        expect(find.text('Checkout MFE'), findsNothing);
        expect(tester.takeException(), isNull);

        // Retry remounts the subtree; the transient fault has cleared.
        await tester.tap(find.text('Retry'));
        await settle(tester);

        expect(find.text('This section stopped working'), findsNothing);
        expect(find.text('Checkout MFE'), findsOneWidget);
        expect(find.text('Cart Identifier: cart_premium_99'), findsOneWidget);
      },
    );

    testWidgets(
      'A transient checkout fault is reported once per mount with mfeId, route and retryCount',
      (tester) async {
        registry = buildHostRegistry(bus);
        final reporter = registry.rootScope.get<InMemoryFaultReporter>();

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));

        final faultBtn = find.text('Simulate Transient Fault');
        await tester.ensureVisible(faultBtn);
        await tester.tap(faultBtn);
        await settle(tester);

        expect(reporter.reports, hasLength(1));
        final report = reporter.reports.single;
        expect(report.mfeId, 'checkout');
        expect(report.route, '/checkout/:cartId');
        expect(report.location, '/checkout/cart_premium_99?fault=true');
        expect(report.retryCount, 0);
        expect(
          report.error.toString(),
          contains('Simulated Checkout MFE Subtree Fault'),
        );

        await tester.tap(find.text('Retry'));
        await settle(tester);
        expect(find.text('Checkout MFE'), findsOneWidget);
        expect(
          reporter.reports,
          hasLength(1),
          reason: 'the retried build succeeded',
        );
      },
    );

    testWidgets(
      'Dashboard shows traced dispatch latency and the MicroBoundary fault feed',
      (tester) async {
        registry = buildHostRegistry(bus);
        final traces = registry.rootScope.get<InMemoryTelemetrySink>();

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));

        final latency = find.textContaining('Dispatch latency p50');
        await tester.ensureVisible(latency);
        expect(find.text('Dispatch latency p50 —'), findsOneWidget);
        expect(find.text('Fault Reports (0)'), findsOneWidget);

        final dispatchBtn = find.text('Dispatch Checkout Intent');
        await tester.ensureVisible(dispatchBtn);
        await tester.tap(dispatchBtn);
        await settle(tester);

        expect(traces.spans.single.ownerMfe, 'checkout');
        expect(traces.spans.single.outcome, MicroSpanOutcome.completed);
        await tester.ensureVisible(latency);
        expect(find.text('Dispatch latency p50 —'), findsNothing);
        expect(latency, findsOneWidget);
        expect(find.textContaining('Spans 1'), findsOneWidget);
        expect(
          find.textContaining(
            'completed 1 · cancelled 0 · faulted 0 · timed out 0',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('@checkout'), findsOneWidget);

        // Fault inside the checkout MFE, then back to the dashboard.
        final faultBtn = find.text('Simulate Transient Fault');
        await tester.ensureVisible(faultBtn);
        await tester.tap(faultBtn);
        await settle(tester);
        expect(find.text('This section stopped working'), findsOneWidget);
        Navigator.of(tester.element(find.text('This section stopped working')))
            .pop();
        await settle(tester);

        final feed = find.text('Fault Reports (1)');
        await tester.ensureVisible(feed);
        expect(feed, findsOneWidget);

        // Symbols outside the bundled Roboto (arrows, dingbats, emoji) make
        // Flutter web download Noto fallback fonts at runtime and render blank
        // when that fails; the dashboard draws such glyphs as icons instead.
        final needsFallbackFont = RegExp(
          '[\u2190-\u2BFF\u{1F000}-\u{1FAFF}]',
          unicode: true,
        );
        final rendered = tester
            .widgetList<RichText>(find.byType(RichText))
            .map((t) => t.text.toPlainText())
            .where(needsFallbackFont.hasMatch)
            .toList();
        expect(rendered, isEmpty);

        // Likewise, a family that is not bundled (e.g. 'monospace') has no
        // registered font on web, so every glyph goes to the CDN fallback.
        const bundledFamilies = {'Roboto', 'MaterialIcons'};
        final unbundled = <String>{};
        for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
          text.text.visitChildren((span) {
            final family = span.style?.fontFamily;
            if (family != null && !bundledFamilies.contains(family)) {
              unbundled.add(family);
            }
            return true;
          });
        }
        expect(unbundled, isEmpty);
        expect(
          find.textContaining(
            'checkout · /checkout/:cartId · retry 0 · Bad state: Simulated Checkout MFE Subtree Fault',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Route guard blocks navigation into the checkout MFE without loading it',
      (tester) async {
        registry = buildHostRegistry(
          bus,
          checkoutGuards: [
            CallbackRouteGuard(
              (settings) => false,
              rejectedBuilder: (_, settings) => Scaffold(
                body: Center(child: Text('Guarded: ${settings.name}')),
              ),
            ),
          ],
        );

        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));

        final mountBtn = find.text('Mount MFE Route');
        await tester.ensureVisible(mountBtn);
        await tester.tap(mountBtn);
        await settle(tester);

        expect(find.text('Guarded: /checkout/cart_premium_99'), findsOneWidget);
        expect(find.text('Checkout MFE'), findsNothing);
        expect(registry.isLoaded('checkout'), isFalse);
      },
    );

    testWidgets(
      'Incompatible contract requirements block MFE route and render incompatibility page',
      (tester) async {
        final app = MicroApp(
          bus: bus,
          host: const FacetdGraphDescriptor(
            mfeId: 'host',
            moduleUri: 'package:host_shell/app.dart',
            nodes: [
              PageNodeSpec(id: 'home', segments: []),
              MountNodeSpec(
                id: 'mount_incompatible',
                parent: 'home',
                addressId: 'fake.incompatible',
              ),
            ],
          ),
          modules: const [
            FacetdGraphDescriptor(
              mfeId: 'fake_incompatible',
              moduleUri: 'package:fake_incompatible/fake.dart',
              requires: {'checkout': '^2.0.0'},
              nodes: [
                PageNodeSpec(
                  id: 'entry',
                  segments: [LiteralSegment('fake_incompatible')],
                ),
              ],
            ),
          ],
          addressBindings: const {'fake.incompatible': 'fake_incompatible'},
          hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
          loaders: {'fake_incompatible': () async {}},
          moduleBuilders: {
            'fake_incompatible': (scope) =>
                throw UnimplementedError('Should not be loaded'),
          },
          providedContracts: {'checkout': checkoutContractVersion},
        );
        registry = app.registry;

        await tester.pumpWidget(
          ShowcaseHostApp(
            registry: registry,
            initialRoute: '/fake_incompatible',
          ),
        );
        await settle(tester);

        expect(registry.isLoaded('fake_incompatible'), isFalse);
        expect(find.text('This page needs an update'), findsWidgets);
        expect(
          find.textContaining(
            'requires "checkout" ^2.0.0, but $checkoutContractVersion is provided.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Catalog → Checkout → headless Receipt pipeline with SHA-256 verification',
      (tester) async {
        registry = buildHostRegistry(bus);
        final hasher = _InlineIsolateManager();
        final receiptService = startReceiptService(
          registry,
          isolateManager: hasher,
        );
        final receipts = <ReceiptGeneratedEvent>[];
        bus.on<ReceiptGeneratedEvent>().listen(receipts.add);
        final cartEvents = <CartUpdatedEvent>[];
        bus.on<CartUpdatedEvent>().listen(cartEvents.add);

        await tester.pumpWidget(
          ShowcaseHostApp(registry: registry, isolateManager: hasher),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(registry.isLoaded('catalog'), isFalse);

        // 1. Browse the catalog (deferred load + fade transition).
        final browseBtn = find.text('Browse Product Catalog');
        await tester.ensureVisible(browseBtn);
        await tester.tap(browseBtn);
        await settle(tester);

        expect(registry.isLoaded('catalog'), isTrue);
        expect(find.text('Catalog MFE'), findsOneWidget);
        expect(find.text('Quantum Laptop Pro'), findsOneWidget);

        // 2. Open a product (modal transition) and hand over to checkout via the bus.
        await tester.tap(find.text('Photon Smartwatch'));
        await settle(tester);
        expect(find.text('Product Details'), findsOneWidget);

        expect(registry.isLoaded('checkout'), isFalse);
        await tester.tap(find.text('Checkout'));
        await settle(tester);

        expect(
          registry.isLoaded('checkout'),
          isTrue,
          reason: 'StartCheckoutIntent lazily loaded checkout',
        );
        expect(cartEvents.single.cartId, 'cart_p-watch');
        expect(find.text('Checkout MFE'), findsOneWidget);
        expect(find.text('Cart Identifier: cart_p-watch'), findsOneWidget);

        // 3. Authorize payment → PaymentAuthorized → receipt hashed by the receipt MFE,
        //    then independently re-hashed by the dashboard.
        await tester.tap(find.text('Authorize Payment (\$173.42)'));
        await settle(tester);

        expect(receiptService.isBusy, isFalse);
        expect(receipts, hasLength(1));
        final receipt = receipts.single;
        expect(receipt.transactionId, startsWith('tx_cart_p-watch_'));
        expect(receipt.sha256Digest, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(
          hasher.calls,
          2,
          reason: 'receipt MFE hash + dashboard re-verification',
        );

        // The envelope can be re-read repeatedly without a double-materialize error.
        final envelope = receipt.receiptEnvelope as TransferableDataEnvelope;
        final first = envelope.materializeBytes();
        expect(envelope.materializeBytes(), same(first));
        expect(
          envelope.materializeJson()['transactionId'],
          receipt.transactionId,
        );
        expect(receipt.byteLength, first.length);
        expect(IsolateManager.sha256HexSync(first), receipt.sha256Digest);

        // 4. Back on the dashboard, the feed shows the independently verified receipt.
        Navigator.of(tester.element(find.text('Product Details'))).pop();
        await settle(tester);
        expect(find.text('Catalog MFE'), findsOneWidget);
        Navigator.of(tester.element(find.text('Catalog MFE'))).pop();
        await settle(tester);

        expect(find.text('Microfrontend Showcase'), findsOneWidget);
        final feedTile = find.textContaining(
          '${receipt.transactionId} · Verified',
        );
        await tester.ensureVisible(feedTile);
        expect(feedTile, findsOneWidget);
        expect(find.textContaining('envelope read ×2'), findsOneWidget);
        expect(
          find.textContaining('ReceiptGenerated: ${receipt.transactionId}'),
          findsOneWidget,
        );

        // Bus handlers of both MFEs survived the route pops (only route child scopes were disposed).
        expect(bus.hasHandler<StartCheckoutIntent>(), isTrue);
        expect(bus.hasHandler<InspectProductIntent>(), isTrue);
        expect(registry.registerOnBusCount('catalog'), 1);
        expect(registry.registerOnBusCount('checkout'), 1);
      },
    );
  });

  test(
    'composition stackFor puts the dashboard and catalog under product links',
    () {
      final bus = MicroContractBus();
      final registry = buildHostRegistry(bus);
      addTearDown(() async {
        await registry.dispose();
        bus.dispose();
      });
      List<String> stack(String location) =>
          registry.composition!.stackFor(Uri.parse(location));

      expect(stack('/'), ['/']);
      expect(stack('/catalog'), ['/', '/catalog']);
      expect(stack('/catalog/product/p-2?ref=mail'), [
        '/',
        '/catalog',
        '/catalog/product/p-2?ref=mail',
      ]);
      expect(stack('/checkout/c-1'), ['/', '/checkout/c-1']);
    },
  );

  test('a hand-composed MicroApp matches the generated stack', () {
    final generatedBus = MicroContractBus();
    final handBus = MicroContractBus();
    final generated = $ShowcaseAppMicroApp(
      bus: generatedBus,
      homeBuilder: (context, params) => const SizedBox.shrink(),
    );
    final hand = MicroApp(
      bus: handBus,
      host: const FacetdGraphDescriptor(
        mfeId: 'host',
        moduleUri: 'package:host_shell/app.dart',
        nodes: [
          PageNodeSpec(id: 'home', segments: []),
          MountNodeSpec(
            id: 'mount_catalog',
            parent: 'home',
            addressId: CatalogPageAddress.nodeId,
          ),
          MountNodeSpec(
            id: 'mount_checkout',
            parent: 'home',
            addressId: CheckoutCartAddress.nodeId,
          ),
        ],
      ),
      modules: [catalogDescriptor, checkoutDescriptor],
      addressBindings: {
        CatalogPageAddress.nodeId: catalogDescriptor.mfeId,
        CheckoutCartAddress.nodeId: checkoutDescriptor.mfeId,
      },
      canonicalMounts: {const NodeKey('', 'mount_checkout')},
      hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
      loaders: {'catalog': () async {}, 'checkout': () async {}},
      moduleBuilders: {
        'catalog': (scope) => throw UnimplementedError(),
        'checkout': (scope) => throw UnimplementedError(),
      },
    );
    addTearDown(() async {
      await generated.registry.dispose();
      await hand.registry.dispose();
      generatedBus.dispose();
      handBus.dispose();
    });

    const urls = <String>[
      '/',
      '/catalog',
      '/catalog/product/p-watch',
      '/catalog/product/p-2?ref=mail',
      '/checkout/c-1',
    ];
    for (final url in urls) {
      expect(
        hand.stackFor(Uri.parse(url)),
        generated.app.stackFor(Uri.parse(url)),
        reason: url,
      );
    }
  });

  group('Router deep links', () {
    late MicroContractBus bus;
    late MicroFederationRegistry registry;

    setUpAll(warmUpFederatedLibraries);

    setUp(() {
      CheckoutModule.resetTransientFaults();
      bus = MicroContractBus();
    });

    tearDown(() async {
      await registry.dispose();
      bus.dispose();
    });

    MicroRouterDelegate delegateOf(WidgetTester tester) =>
        MicroNavigation.maybeDelegateOf(
          tester.element(find.byType(Navigator).first),
        )!;

    List<String> stackOf(WidgetTester tester) =>
        delegateOf(tester).stack.map((c) => c.location).toList();

    testWidgets(
      'cold start at a product URL lazily loads catalog; back returns to /catalog, then the dashboard',
      (tester) async {
        registry = buildHostRegistry(bus);
        expect(registry.isLoaded('catalog'), isFalse);

        await tester.pumpWidget(
          ShowcaseHostApp(
            registry: registry,
            initialRoute: CatalogRoutes.product('p-watch'),
          ),
        );
        await settle(tester);

        expect(registry.isLoaded('catalog'), isTrue);
        expect(registry.isLoaded('checkout'), isFalse);
        expect(find.text('Product Details'), findsOneWidget);
        expect(find.text('SKU: p-watch · Wearables'), findsOneWidget);
        expect(stackOf(tester), ['/', '/catalog', '/catalog/product/p-watch']);

        // Deep-linked pages are deferred on cold start, so they use the
        // platform's default MaterialPageRoute transition (800ms fade-forwards
        // on Android) rather than the MFE's declared one.
        expect(await tester.binding.handlePopRoute(), isTrue);
        await settle(tester, frames: 12);
        expect(find.text('Product Details'), findsNothing);
        expect(find.text('Catalog MFE'), findsOneWidget);
        expect(delegateOf(tester).currentConfiguration.location, '/catalog');

        expect(await tester.binding.handlePopRoute(), isTrue);
        await settle(tester, frames: 12);
        expect(find.text('Microfrontend Showcase'), findsOneWidget);
        expect(delegateOf(tester).currentConfiguration.location, '/');

        // Module scope and bus handlers survive; only route child scopes went (INV-05).
        expect(bus.hasHandler<InspectProductIntent>(), isTrue);
        expect(registry.registerOnBusCount('catalog'), 1);
      },
    );

    testWidgets(
      'a guarded URL shows the rejection page without loading the MFE',
      (tester) async {
        registry = buildHostRegistry(
          bus,
          checkoutGuards: [
            CallbackRouteGuard(
              (settings) => false,
              rejectedBuilder: (_, settings) => Scaffold(
                body: Center(child: Text('Guarded: ${settings.name}')),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ShowcaseHostApp(registry: registry, initialRoute: '/checkout/c-1'),
        );
        await settle(tester);

        expect(find.text('Guarded: /checkout/c-1'), findsOneWidget);
        expect(registry.isLoaded('checkout'), isFalse);
        expect(stackOf(tester), ['/', '/checkout/c-1']);
      },
    );

    testWidgets('in-app navigation keeps the URL in sync with the top page', (
      tester,
    ) async {
      registry = buildHostRegistry(bus);
      await tester.pumpWidget(ShowcaseHostApp(registry: registry));
      await tester.pump(const Duration(milliseconds: 200));
      expect(delegateOf(tester).currentConfiguration.location, '/');

      final browseBtn = find.text('Browse Product Catalog');
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await settle(tester);
      expect(stackOf(tester), ['/', '/catalog']);

      await tester.tap(find.text('Photon Smartwatch'));
      await settle(tester);
      expect(stackOf(tester), ['/', '/catalog', '/catalog/product/p-watch']);

      await tester.tap(find.text('Checkout'));
      await settle(tester);
      expect(find.text('Cart Identifier: cart_p-watch'), findsOneWidget);
      expect(
        delegateOf(tester).currentConfiguration.location,
        '/checkout/cart_p-watch',
      );

      await tester.tap(find.text('Authorize Payment (\$173.42)'));
      await settle(tester);
      expect(
        delegateOf(tester).currentConfiguration.location,
        '/catalog/product/p-watch',
      );
    });

    testWidgets('restartAndRestore restores the page stack and MFE state', (
      tester,
    ) async {
      registry = buildHostRegistry(bus);
      await tester.pumpWidget(ShowcaseHostApp(registry: registry));
      await tester.pump(const Duration(milliseconds: 200));

      final browseBtn = find.text('Browse Product Catalog');
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await settle(tester);
      await tester.tap(find.text('Photon Smartwatch'));
      await settle(tester);
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      expect(find.text('Quantity: 3'), findsOneWidget);

      await tester.restartAndRestore();
      await settle(tester);

      expect(stackOf(tester), ['/', '/catalog', '/catalog/product/p-watch']);
      expect(find.text('Product Details'), findsOneWidget);
      expect(find.text('Quantity: 3'), findsOneWidget);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await settle(tester);
      expect(find.text('Catalog MFE'), findsOneWidget);
    });
  });
}
