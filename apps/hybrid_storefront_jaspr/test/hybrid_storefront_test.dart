import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:hybrid_storefront_jaspr/hybrid_storefront_app.dart';
import 'package:hybrid_storefront_jaspr/ssr_renderer.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr_test/jaspr_test.dart';

void main() {
  setUpAll(warmUpHybridStorefront);

  group('SSR HTML & SEO guarantees', () {
    test(
      'renders indexable HTML on / and /catalog without Flutter Web engine',
      () async {
        final homeHtml = await renderStorefrontSsr(route: '/');
        expect(homeHtml, contains('<html lang="en">'));
        expect(homeHtml, contains('<title>'));
        expect(homeHtml, contains('href="#main-content"'));
        expect(homeHtml, contains('class="facetd-skip-link"'));
        expect(homeHtml, contains('id="main-content"'));
        expect(homeHtml, contains('tabindex="-1"'));
        expect(homeHtml, contains('aria-current="page"'));
        expect(homeHtml, contains('name="description"'));
        expect(homeHtml, contains('Fast-TTFB Jaspr SSR Storefront'));
        expect(homeHtml, contains('Facetd Studio Deck'));
        expect(homeHtml, contains('--facetd-surface-primary: #2196f3'));
        expect(homeHtml, contains('/island_loader.js'));

        // Strictly zero eager Flutter Web engine or deferred chunk references.
        expect(homeHtml, isNot(contains('flutter_bootstrap.js')));
        expect(homeHtml, isNot(contains('main.dart.js')));
        expect(homeHtml, isNot(contains('canvaskit')));
        expect(homeHtml, isNot(contains('facetd-flutter-island')));

        final catalogHtml = await renderStorefrontSsr(route: '/catalog');
        expect(catalogHtml, contains('Storefront Catalog'));
        expect(catalogHtml, contains('DTCG Token Reference Kit'));
        expect(catalogHtml, isNot(contains('flutter_bootstrap.js')));
        expect(catalogHtml, isNot(contains('main.dart.js')));
        expect(catalogHtml, isNot(contains('canvaskit')));

        // Valid button classes, nav target size rules, and focus rings.
        for (final html in <String>[homeHtml, catalogHtml]) {
          expect(html, isNot(contains('facetd-btn-primary')));
          expect(html, isNot(contains('facetd-btn-secondary')));
          expect(html, isNot(contains('--facetd-spacing-xs')));
          expect(html, contains('facetd-btn-filled'));
          expect(html, contains('facetd-btn-outlined'));
          expect(html, contains('min-height: 24px;'));
          expect(html, contains('min-width: 24px;'));
          expect(html, contains('.hybrid-nav a:focus-visible'));
          expect(html, contains('outline: 2px solid var(--facetd-surface-on-primary);'));
        }
      },
    );

    test(
      'checkout route denies SSR island mount when checkout.access is missing',
      () async {
        final deniedHtml = await renderStorefrontSsr(
          route: '/checkout/cart_ssr_1',
          initialGrants: const CapabilityGrants(<String>{}),
        );
        expect(deniedHtml, contains('Access denied'));
        expect(deniedHtml, contains('checkout.access'));
        expect(deniedHtml, isNot(contains('facetd-flutter-island')));

        final allowedHtml = await renderStorefrontSsr(
          route: '/checkout/cart_ssr_1',
          initialGrants: const CapabilityGrants(<String>{
            checkoutAccessCapability,
          }),
        );
        expect(allowedHtml, contains('facetd-flutter-island'));
        expect(allowedHtml, contains('/island/index.html?cartId=cart_ssr_1'));
      },
    );
  });

  group('Jaspr MFE <-> Deferred Flutter Web Island federation', () {
    testComponents(
      'loads catalog MFE on demand, gates checkout island via ACL, and exchanges typed bus messages',
      (tester) async {
        final transportPair = InMemoryIslandTransportPair();
        final islandBus = MicroContractBus();
        final islandGrants = RuntimeCapabilityGrantController();
        HybridIslandClientBridge? islandBridge;

        islandBus.registerIntentHandler<StartCheckoutIntent, CheckoutResult>((
          intent,
        ) async {
          return MicroCompleted<CheckoutResult>(
            CartModifiedResult(cartId: intent.cartId),
          );
        });
        islandBus.registerIntentHandler<OneClickBuyIntent, CheckoutResult>((
          intent,
        ) async {
          islandBus.fireEvent(
            PaymentAuthorized(transactionId: 'tx_1click_${intent.productId}'),
          );
          return MicroCompleted<CheckoutResult>(
            CartModifiedResult(cartId: 'cart_instant_${intent.productId}'),
          );
        });

        final session = HybridStorefrontSession(
          initialGrants: const CapabilityGrants(<String>{}),
          islandTransportFactory: (cartId) {
            islandBridge = HybridIslandClientBridge(
              islandId: 'checkout_island',
              initialRoute: CheckoutRoutes.cart(cartId),
              bus: islandBus,
              grantController: islandGrants,
              transport: transportPair.island,
            );
            return transportPair.shell;
          },
        );
        addTearDown(() async {
          await session.dispose();
          await islandBridge?.dispose();
          await transportPair.close();
          islandBus.dispose();
        });

        tester.pumpComponent(HybridStorefrontApp(session: session));
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(find.text('Fast-TTFB Jaspr SSR Storefront'), findsOneComponent);
        expect(session.app.registry.isLoaded('storefront_catalog'), isFalse);
        expect(session.isIslandMounted, isFalse);

        // Navigate to Catalog MFE -> loads storefront_catalog_jaspr_mfe lazily.
        await tester.click(
          find.ancestor(
            of: find.text('Browse Catalog MFE'),
            matching: find.tag('button'),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(session.app.registry.isLoaded('storefront_catalog'), isTrue);
        expect(find.text('Storefront Catalog'), findsOneComponent);
        expect(session.isIslandMounted, isFalse);

        // Click "Add to cart" inside Jaspr catalog MFE -> fires CartUpdatedEvent.
        await tester.click(
          find
              .ancestor(
                of: find.text('Add to cart'),
                matching: find.tag('button'),
              )
              .first,
        );
        await Future<void>.delayed(Duration.zero);
        await tester.pump();
        expect(session.cartItemCount, 1);

        // Attempt to open Checkout Island while checkout.access is NOT granted.
        await tester.click(
          find.ancestor(
            of: find.text('Checkout Island'),
            matching: find.tag('a'),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(find.text('Access denied'), findsOneComponent);
        expect(session.isIslandMounted, isFalse);

        // Grant checkout.access -> reactive router activates the island.
        session.grantController.grant(checkoutAccessCapability);
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(session.isIslandMounted, isTrue);
        expect(islandBridge, isNotNull);
        expect(
          islandGrants.value.allowsCapability(checkoutAccessCapability),
          isTrue,
        );

        // Dispatch typed CheckoutIntent from shell bus -> handled by island over wire.
        final startResult = await session.bus
            .dispatch<StartCheckoutIntent, CheckoutResult>(
              StartCheckoutIntent(cartId: session.activeCartId),
            );
        expect(startResult, isA<MicroCompleted<CheckoutResult>>());

        final oneClickResult = await session.bus
            .dispatch<OneClickBuyIntent, CheckoutResult>(
              OneClickBuyIntent(productId: 'sku-studio-deck'),
            );
        expect(oneClickResult, isA<MicroCompleted<CheckoutResult>>());
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(
          session.authorizedTransactions,
          contains('tx_1click_sku-studio-deck'),
        );
      },
    );

    test('two storefront sessions remain completely isolated', () async {
      final first = HybridStorefrontSession(
        initialGrants: const CapabilityGrants(<String>{
          checkoutAccessCapability,
        }),
      );
      final second = HybridStorefrontSession();
      addTearDown(() async {
        await first.dispose();
        await second.dispose();
      });

      first.bus.fireEvent(
        const CartUpdatedEvent(cartId: 'cart_first', itemCount: 2),
      );
      await Future<void>.delayed(Duration.zero);

      expect(first.cartItemCount, 2);
      expect(second.cartItemCount, 0);
      expect(first.hasCheckoutAccess, isTrue);
      expect(second.hasCheckoutAccess, isFalse);
    });

    testComponents(
      'HybridStorefrontApp updates aria-current="page" across route transitions',
      (tester) async {
        final session = HybridStorefrontSession(
          initialGrants: const CapabilityGrants(<String>{
            checkoutAccessCapability,
          }),
        );
        addTearDown(session.dispose);

        tester.pumpComponent(HybridStorefrontApp(session: session));
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        a navLink(String label) => find
            .ancestor(of: find.text(label), matching: find.byType(a))
            .evaluate()
            .single
            .component as a;

        expect(navLink('Home').attributes?['aria-current'], 'page');
        expect(navLink('Catalog MFE').attributes?['aria-current'], isNull);
        expect(navLink('Checkout Island').attributes?['aria-current'], isNull);

        await tester.click(
          find.ancestor(of: find.text('Catalog MFE'), matching: find.tag('a')),
        );
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(navLink('Home').attributes?['aria-current'], isNull);
        expect(navLink('Catalog MFE').attributes?['aria-current'], 'page');
        expect(navLink('Checkout Island').attributes?['aria-current'], isNull);

        await tester.click(
          find.ancestor(
            of: find.text('Checkout Island'),
            matching: find.tag('a'),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        await tester.pump();

        expect(navLink('Home').attributes?['aria-current'], isNull);
        expect(navLink('Catalog MFE').attributes?['aria-current'], isNull);
        expect(navLink('Checkout Island').attributes?['aria-current'], 'page');
      },
    );
  });
}
