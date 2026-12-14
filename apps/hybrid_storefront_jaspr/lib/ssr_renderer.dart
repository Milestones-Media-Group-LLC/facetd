import 'dart:convert';

import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

import 'hybrid_storefront_app.dart';

bool _jasprInitialized = false;

/// Renders a full SEO-friendly SSR HTML document for [route] without eagerly
/// loading any Flutter Web engine or deferred MFE chunks.
Future<String> renderStorefrontSsr({
  String route = '/',
  CapabilityGrants initialGrants = const CapabilityGrants(<String>{}),
  bool dark = false,
  String title = 'Facetd Hybrid Storefront — Jaspr SSR + Flutter Web Island',
  String description =
      'Fast-TTFB Jaspr SSR storefront shell styled with W3C DTCG tokens and '
      'capability-gated deferred Flutter Web MFE checkout islands.',
}) async {
  if (!_jasprInitialized) {
    Jaspr.initializeApp();
    _jasprInitialized = true;
  }
  // Ensure Jaspr MFE library is available during SSR when rendering /catalog.
  await warmUpHybridStorefront();

  final session = HybridStorefrontSession(initialGrants: initialGrants);
  try {
    final resolution = resolveJasprRoute(session.app, Uri.parse(route));
    if (resolution is JasprRouteMatched && resolution.mfeId != null) {
      await session.app.chunks.load(resolution.mfeId!);
    }
    final result = await renderComponent(
      Document(
        title: title,
        meta: <String, String>{
          'description': description,
          'viewport': 'width=device-width, initial-scale=1',
        },
        head: const <Component>[script(src: '/island_loader.js', defer: true)],
        body: HybridStorefrontApp(
          session: session,
          initialRoute: route,
          dark: dark,
        ),
      ),
    );
    return utf8.decode(result.body);
  } finally {
    await session.dispose();
  }
}
