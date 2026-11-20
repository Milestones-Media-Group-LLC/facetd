// The suite exercises the pageless adapters kept until M18.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:catalog_contract/catalog_contract.dart';
import 'package:catalog_mfe/catalog_module.dart';
import 'package:catalog_mfe/catalog_module.descriptor.g.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';

void main() {
  late MicroContractBus bus;
  late DefaultMicroScope scope;
  late $CatalogModuleFederation federation;

  setUp(() {
    bus = MicroContractBus();
    scope = DefaultMicroScope(bus: bus);
    federation = $CatalogModuleFederation(scope);
    federation.registerOnBus(bus);
  });

  tearDown(() async {
    await scope.dispose();
    bus.dispose();
  });

  Widget host({required Widget home, RouteFactory? extraRoutes}) {
    return MaterialApp(
      theme: ThemeData(extensions: [MfeDesignTokens.baseline()]),
      home: home,
      onGenerateRoute: (settings) =>
          federation.onGenerateRoute(settings) ?? extraRoutes?.call(settings),
    );
  }

  group('CatalogModule federation', () {
    test('declares its routes and transitions', () {
      expect($CatalogModuleFederation.mfeId, 'catalog');
      expect(
        $CatalogModuleFederation.routePatterns,
        ['/catalog', '/catalog/product/:productId'],
      );
      expect(
        $CatalogModuleFederation.routeTransitions,
        {
          '/catalog': MicroTransition.fade,
          '/catalog/product/:productId': MicroTransition.modal,
        },
      );
    });

    test('builders keys match descriptor node ids', () {
      expect($CatalogModuleFederation.builders.keys, catalogDescriptor.nodes.map((node) => node.id));
      expect(catalogDescriptor.moduleUri, 'package:catalog_mfe/catalog_module.dart');
      expect(catalogDescriptor.mfeId, 'catalog');
      expect(catalogDescriptor.requires, {'checkout': '^1.0.0'});
      expect(catalogDescriptor.intents, {BrowseCatalogIntent, InspectProductIntent});
      final product = catalogDescriptor.nodes.singleWhere((node) => node.id == 'productPage');
      expect(product, isA<PageNodeSpec>());
      final page = product as PageNodeSpec;
      expect(page.parent, 'catalogPage');
      expect(page.segments, [
        const LiteralSegment('product'),
        const ParamSegment('productId'),
      ]);
    });

    test('onRegister handles BrowseCatalogIntent and InspectProductIntent', () async {
      final browsed = await bus.dispatch<BrowseCatalogIntent, CatalogResult>(
        const BrowseCatalogIntent(),
      );
      expect(browsed, isA<MicroCompleted<CatalogResult>>());
      final browsedResult =
          (browsed as MicroCompleted<CatalogResult>).result as CatalogBrowsedResult;
      expect(browsedResult.productIds, ['p-laptop', 'p-headphones', 'p-watch', 'p-lamp']);

      final filtered = await bus.dispatch<BrowseCatalogIntent, CatalogResult>(
        const BrowseCatalogIntent(category: 'Audio'),
      );
      expect(
        ((filtered as MicroCompleted<CatalogResult>).result as CatalogBrowsedResult)
            .productIds,
        ['p-headphones'],
      );

      final inspected = await bus.dispatch<InspectProductIntent, CatalogResult>(
        const InspectProductIntent(productId: 'p-laptop'),
      );
      final selected =
          (inspected as MicroCompleted<CatalogResult>).result as ProductSelectedResult;
      expect(selected.name, 'Quantum Laptop Pro');
      expect(selected.priceCents, 149900);

      final unknown = await bus.dispatch<InspectProductIntent, CatalogResult>(
        const InspectProductIntent(productId: 'nope'),
      );
      expect(unknown, isA<MicroCancelled<CatalogResult>>());
    });

    test('onGenerateRoute emits fade (list) and modal (detail) PageRouteBuilders', () {
      final list = federation.onGenerateRoute(const RouteSettings(name: '/catalog'));
      expect(list, isA<PageRouteBuilder<dynamic>>());
      expect((list as PageRouteBuilder<dynamic>).fullscreenDialog, isFalse);

      final detail = federation.onGenerateRoute(
        const RouteSettings(name: '/catalog/product/p-watch'),
      );
      expect(detail, isA<PageRouteBuilder<dynamic>>());
      expect((detail as PageRouteBuilder<dynamic>).fullscreenDialog, isTrue);

      expect(federation.onGenerateRoute(const RouteSettings(name: '/checkout/x')), isNull);
    });
  });

  group('Catalog routes', () {
    testWidgets('renders the product list through design tokens', (tester) async {
      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) => federation.handleRoute('/catalog', context)!,
          ),
        ),
      );

      expect(find.text('Catalog MFE'), findsOneWidget);
      expect(find.text('Quantum Laptop Pro'), findsOneWidget);
      expect(find.text('\$1499.00'), findsOneWidget);
      expect(find.text('Aurora Desk Lamp'), findsOneWidget);
      expect(find.text('Buy now'), findsNWidgets(4));
      expect(find.byType(MicroBoundary<MicroIntent, MicroResult>), findsOneWidget);
    });

    testWidgets('Buy now dispatches OneClickBuyIntent and fires CartUpdatedEvent', (tester) async {
      final buys = <OneClickBuyIntent>[];
      bus.registerIntentHandler<OneClickBuyIntent, CartModifiedResult>((intent) async {
        buys.add(intent);
        return MicroCompleted(CartModifiedResult(cartId: 'cart_instant_${intent.productId}'));
      });
      final cartEvents = <CartUpdatedEvent>[];
      bus.on<CartUpdatedEvent>().listen(cartEvents.add);

      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) => federation.handleRoute('/catalog', context)!,
          ),
        ),
      );

      await tester.tap(find.text('Buy now').first);
      await tester.pumpAndSettle();

      expect(buys.single.productId, 'p-laptop');
      expect(cartEvents.single.cartId, 'cart_instant_p-laptop');
      expect(find.text('Purchased Quantum Laptop Pro (cart cart_instant_p-laptop)'), findsOneWidget);
    });

    testWidgets('Buy now without a checkout handler reports unavailability instead of crashing', (tester) async {
      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) => federation.handleRoute('/catalog', context)!,
          ),
        ),
      );

      await tester.tap(find.text('Buy now').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('Checkout MFE unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping a product opens the modal detail route', (tester) async {
      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) => federation.handleRoute('/catalog', context)!,
          ),
        ),
      );

      await tester.tap(find.text('Photon Smartwatch'));
      await tester.pumpAndSettle();

      expect(find.text('Product Details'), findsOneWidget);
      expect(find.text('Photon Smartwatch'), findsOneWidget);
      expect(find.text('SKU: p-watch · Wearables'), findsOneWidget);
      expect(find.text('Checkout'), findsOneWidget);
    });

    testWidgets('Checkout dispatches StartCheckoutIntent then navigates to the checkout route', (tester) async {
      final starts = <StartCheckoutIntent>[];
      bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((intent) async {
        starts.add(intent);
        return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
      });

      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).pushNamed(CatalogRoutes.product('p-lamp')),
              child: const Text('open'),
            ),
          ),
          extraRoutes: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Text('Host handled ${settings.name}'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Aurora Desk Lamp'), findsOneWidget);

      await tester.tap(find.text('Checkout'));
      await tester.pumpAndSettle();

      expect(starts.single.cartId, 'cart_p-lamp');
      expect(find.text('Host handled /checkout/cart_p-lamp'), findsOneWidget);
    });

    testWidgets('unknown products render a not-found state', (tester) async {
      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) =>
                federation.handleRoute('/catalog/product/missing', context)!,
          ),
        ),
      );

      expect(find.text('Product not found: missing'), findsOneWidget);
    });

    testWidgets('host-provided CatalogRepository on the scope overrides the demo data', (tester) async {
      scope.registerSingleton<CatalogRepository>(
        const CatalogRepository([
          CatalogProduct(
            id: 'p-test',
            name: 'Injected Widget',
            tagline: 'Resolved via hierarchical MicroScope DI.',
            category: 'Test',
            priceCents: 100,
          ),
        ]),
      );

      await tester.pumpWidget(
        host(
          home: Builder(
            builder: (context) => federation.handleRoute('/catalog', context)!,
          ),
        ),
      );

      expect(find.text('Injected Widget'), findsOneWidget);
      expect(find.text('Quantum Laptop Pro'), findsNothing);
    });
  });

  group('State restoration', () {
    Widget restorableHost() => MaterialApp(
      restorationScopeId: 'app',
      theme: ThemeData(extensions: [MfeDesignTokens.baseline()]),
      home: Builder(
        builder: (context) =>
            federation.handleRoute(CatalogRoutes.product('p-watch'), context)!,
      ),
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => Text('Host handled ${settings.name}'),
      ),
    );

    testWidgets('the selected quantity survives restartAndRestore', (tester) async {
      await tester.pumpWidget(restorableHost());
      expect(find.text('Quantity: 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      expect(find.text('Quantity: 3'), findsOneWidget);

      await tester.restartAndRestore();

      expect(find.text('Photon Smartwatch'), findsOneWidget);
      expect(find.text('Quantity: 3'), findsOneWidget);
    });

    testWidgets('quantity is clamped and reaches the cart as CartUpdatedEvent.itemCount', (tester) async {
      final cartEvents = <CartUpdatedEvent>[];
      bus.on<CartUpdatedEvent>().listen(cartEvents.add);
      bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>(
        (intent) async => MicroCompleted(CartModifiedResult(cartId: intent.cartId)),
      );
      await tester.pumpWidget(restorableHost());

      await tester.tap(find.byTooltip('Decrease quantity'));
      await tester.pump();
      expect(find.text('Quantity: 1'), findsOneWidget, reason: 'never below 1');

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      await tester.tap(find.text('Checkout'));
      await tester.pumpAndSettle();

      expect(cartEvents.single.itemCount, 2);
      expect(find.text('Host handled /checkout/cart_p-watch'), findsOneWidget);
    });
  });
}
