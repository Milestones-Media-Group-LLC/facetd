import 'package:catalog_contract/catalog_contract.dart';
import 'package:catalog_mfe/catalog_module.dart';
import 'package:catalog_mfe/catalog_module.descriptor.g.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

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

  Widget routeWidget(String path) {
    final page = federation.buildPage(RouteSettings(name: path))!;
    return (page as MicroPage<Object?>).child;
  }

  Widget host({required Widget home, RouteFactory? extraRoutes}) {
    return Builder(
      builder: (outerContext) => MaterialApp(
        theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
        home: home,
        onGenerateRoute: (settings) =>
            federation.buildPage(settings)?.createRoute(outerContext) ??
            extraRoutes?.call(settings),
      ),
    );
  }

  group('CatalogModule federation', () {
    test('declares its routes and transitions', () {
      expect($CatalogModuleFederation.mfeId, 'catalog');
      expect($CatalogModuleFederation.routePatterns, [
        '/catalog',
        '/catalog/product/:productId',
      ]);
      expect($CatalogModuleFederation.routeTransitions, {
        '/catalog': MicroTransition.fade,
        '/catalog/product/:productId': MicroTransition.modal,
      });
    });

    test('builders keys match descriptor node ids', () {
      expect(
        federation.builders.keys,
        catalogDescriptor.nodes.map((node) => node.id),
      );
      expect(
        $CatalogModuleFederation.nodeIds,
        catalogDescriptor.nodes.map((node) => node.id).toSet(),
      );
      expect(
        catalogDescriptor.moduleUri,
        'package:catalog_mfe/catalog_module.dart',
      );
      expect(catalogDescriptor.mfeId, 'catalog');
      expect(catalogDescriptor.requires, {'checkout': '^1.0.0'});
      expect(catalogDescriptor.intents, {
        BrowseCatalogIntent,
        InspectProductIntent,
      });
      final product = catalogDescriptor.nodes.singleWhere(
        (node) => node.id == 'productPage',
      );
      expect(product, isA<PageNodeSpec>());
      final page = product as PageNodeSpec;
      expect(page.parent, 'catalogPage');
      expect(page.segments, [
        const LiteralSegment('product'),
        const ParamSegment('productId'),
      ]);
    });

    test(
      'onRegister handles BrowseCatalogIntent and InspectProductIntent',
      () async {
        final browsed = await bus.dispatch<BrowseCatalogIntent, CatalogResult>(
          const BrowseCatalogIntent(),
        );
        expect(browsed, isA<MicroCompleted<CatalogResult>>());
        final browsedResult =
            (browsed as MicroCompleted<CatalogResult>).result
                as CatalogBrowsedResult;
        expect(browsedResult.productIds, [
          'p-laptop',
          'p-headphones',
          'p-watch',
          'p-lamp',
        ]);

        final filtered = await bus.dispatch<BrowseCatalogIntent, CatalogResult>(
          const BrowseCatalogIntent(category: 'Audio'),
        );
        expect(
          ((filtered as MicroCompleted<CatalogResult>).result
                  as CatalogBrowsedResult)
              .productIds,
          ['p-headphones'],
        );

        final inspected = await bus
            .dispatch<InspectProductIntent, CatalogResult>(
              const InspectProductIntent(productId: 'p-laptop'),
            );
        final selected =
            (inspected as MicroCompleted<CatalogResult>).result
                as ProductSelectedResult;
        expect(selected.name, 'Quantum Laptop Pro');
        expect(selected.priceCents, 149900);

        final unknown = await bus.dispatch<InspectProductIntent, CatalogResult>(
          const InspectProductIntent(productId: 'nope'),
        );
        expect(unknown, isA<MicroCancelled<CatalogResult>>());
      },
    );

    testWidgets(
      'custom CatalogRepository on MicroScope serves both bus intents and UI routes',
      (tester) async {
        final scopedBus = MicroContractBus();
        final scopedRoot = DefaultMicroScope(bus: scopedBus);
        addTearDown(() async {
          await scopedRoot.dispose();
          scopedBus.dispose();
        });
        scopedRoot.registerSingleton<CatalogRepository>(
          const CatalogRepository([
            CatalogProduct(
              id: 'p-custom',
              name: 'Scoped Photon',
              tagline: 'Served via scoped onRegister and UI DI.',
              category: 'Custom',
              priceCents: 4200,
            ),
          ]),
        );

        final customFed = $CatalogModuleFederation(scopedRoot);
        customFed.registerOnBus(scopedBus);

        final browsed = await scopedBus
            .dispatch<BrowseCatalogIntent, CatalogResult>(
              const BrowseCatalogIntent(),
            );
        final browsedIds =
            ((browsed as MicroCompleted<CatalogResult>).result
                    as CatalogBrowsedResult)
                .productIds;
        expect(browsedIds, ['p-custom']);

        final inspected = await scopedBus
            .dispatch<InspectProductIntent, CatalogResult>(
              const InspectProductIntent(productId: 'p-custom'),
            );
        final selected =
            (inspected as MicroCompleted<CatalogResult>).result
                as ProductSelectedResult;
        expect(selected.name, 'Scoped Photon');
        expect(selected.priceCents, 4200);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
            home: Builder(
              builder: (context) =>
                  customFed.builders['catalogPage']!(context, const {}),
            ),
          ),
        );
        expect(find.text('Scoped Photon'), findsOneWidget);
      },
    );

    testWidgets('buildPage emits fade (list) and modal (detail) MicroPages', (
      tester,
    ) async {
      final list = federation.buildPage(const RouteSettings(name: '/catalog'));
      expect(list, isA<MicroPage<Object?>>());
      final listPage = list as MicroPage<Object?>;
      expect(listPage.transition, MicroTransition.fade);
      expect(listPage.fullscreenDialog, isFalse);

      final detail = federation.buildPage(
        const RouteSettings(name: '/catalog/product/p-watch'),
      );
      expect(detail, isA<MicroPage<Object?>>());
      final detailPage = detail as MicroPage<Object?>;
      expect(detailPage.transition, MicroTransition.modal);
      expect(detailPage.fullscreenDialog, isTrue);

      late Route<Object?> detailRoute;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              detailRoute = detailPage.createRoute(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(detailRoute, isA<PageRouteBuilder<Object?>>());
      expect(
        (detailRoute as PageRouteBuilder<Object?>).fullscreenDialog,
        isTrue,
      );

      expect(
        federation.buildPage(const RouteSettings(name: '/checkout/x')),
        isNull,
      );
    });
  });

  group('Catalog routes', () {
    testWidgets('renders the product list through design tokens', (
      tester,
    ) async {
      await tester.pumpWidget(host(home: routeWidget('/catalog')));

      expect(find.text('Catalog MFE'), findsOneWidget);
      expect(find.text('Quantum Laptop Pro'), findsOneWidget);
      expect(find.text('\$1499.00'), findsOneWidget);
      expect(find.text('Aurora Desk Lamp'), findsOneWidget);
      expect(find.text('Buy now'), findsNWidgets(4));
      expect(
        find.byType(MicroBoundary<MicroIntent, MicroResult>),
        findsOneWidget,
      );
    });

    testWidgets(
      'Buy now dispatches OneClickBuyIntent and fires CartUpdatedEvent',
      (tester) async {
        final buys = <OneClickBuyIntent>[];
        bus.registerIntentHandler<OneClickBuyIntent, CartModifiedResult>((
          intent,
        ) async {
          buys.add(intent);
          return MicroCompleted(
            CartModifiedResult(cartId: 'cart_instant_${intent.productId}'),
          );
        });
        final cartEvents = <CartUpdatedEvent>[];
        bus.on<CartUpdatedEvent>().listen(cartEvents.add);

        await tester.pumpWidget(host(home: routeWidget('/catalog')));

        await tester.tap(find.text('Buy now').first);
        await tester.pumpAndSettle();

        expect(buys.single.productId, 'p-laptop');
        expect(cartEvents.single.cartId, 'cart_instant_p-laptop');
        expect(
          find.text(
            'Purchased Quantum Laptop Pro (cart cart_instant_p-laptop)',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Buy now without a checkout handler reports unavailability instead of crashing',
      (tester) async {
        await tester.pumpWidget(host(home: routeWidget('/catalog')));

        await tester.tap(find.text('Buy now').first);
        await tester.pumpAndSettle();

        expect(find.textContaining('Checkout MFE unavailable'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('tapping a product opens the modal detail route', (
      tester,
    ) async {
      await tester.pumpWidget(host(home: routeWidget('/catalog')));

      await tester.tap(find.text('Photon Smartwatch'));
      await tester.pumpAndSettle();

      expect(find.text('Product Details'), findsOneWidget);
      expect(find.text('Photon Smartwatch'), findsOneWidget);
      expect(find.text('SKU: p-watch · Wearables'), findsOneWidget);
      expect(find.text('Checkout'), findsOneWidget);
    });

    testWidgets(
      'Checkout dispatches StartCheckoutIntent then navigates to the checkout route',
      (tester) async {
        final starts = <StartCheckoutIntent>[];
        bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((
          intent,
        ) async {
          starts.add(intent);
          return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
        });

        await tester.pumpWidget(
          host(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamed(CatalogRoutes.product('p-lamp')),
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
      },
    );

    testWidgets('unknown products render a not-found state', (tester) async {
      await tester.pumpWidget(
        host(home: routeWidget('/catalog/product/missing')),
      );

      expect(find.text('Product not found: missing'), findsOneWidget);
    });

    testWidgets(
      'host-provided CatalogRepository on the scope overrides the demo data',
      (tester) async {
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

        await tester.pumpWidget(host(home: routeWidget('/catalog')));

        expect(find.text('Injected Widget'), findsOneWidget);
        expect(find.text('Quantum Laptop Pro'), findsNothing);
      },
    );
  });

  group('State restoration', () {
    Widget restorableHost() => MaterialApp(
      restorationScopeId: 'app',
      theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
      home: routeWidget(CatalogRoutes.product('p-watch')),
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => Text('Host handled ${settings.name}'),
      ),
    );

    testWidgets('the selected quantity survives restartAndRestore', (
      tester,
    ) async {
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

    testWidgets(
      'quantity is clamped and reaches the cart as CartUpdatedEvent.itemCount',
      (tester) async {
        final cartEvents = <CartUpdatedEvent>[];
        bus.on<CartUpdatedEvent>().listen(cartEvents.add);
        bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>(
          (intent) async =>
              MicroCompleted(CartModifiedResult(cartId: intent.cartId)),
        );
        await tester.pumpWidget(restorableHost());

        await tester.tap(find.byTooltip('Decrease quantity'));
        await tester.pump();
        expect(
          find.text('Quantity: 1'),
          findsOneWidget,
          reason: 'never below 1',
        );

        await tester.tap(find.byTooltip('Increase quantity'));
        await tester.pump();
        await tester.tap(find.text('Checkout'));
        await tester.pumpAndSettle();

        expect(cartEvents.single.itemCount, 2);
        expect(
          find.text('Host handled /checkout/cart_p-watch'),
          findsOneWidget,
        );
      },
    );
  });
}
