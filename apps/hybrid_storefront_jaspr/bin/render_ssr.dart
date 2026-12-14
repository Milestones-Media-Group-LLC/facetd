import 'dart:io';

import 'package:facetd_core/facetd_core.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:hybrid_storefront_jaspr/island_loader_js.dart';
import 'package:hybrid_storefront_jaspr/ssr_renderer.dart';

/// Renders static SSR HTML + minimal island loader JS into `build/ssr/` for
/// deterministic CI SEO assertions and byte-budget verification.
Future<void> main(List<String> args) async {
  var outPath = 'apps/hybrid_storefront_jaspr/build/ssr';
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--out' && i + 1 < args.length) {
      outPath = args[++i];
    } else if (arg.startsWith('--out=')) {
      outPath = arg.substring('--out='.length);
    }
  }

  final outDir = Directory(outPath);
  outDir.createSync(recursive: true);

  final indexHtml = await renderStorefrontSsr(route: '/');
  final catalogHtml = await renderStorefrontSsr(route: '/catalog');
  final checkoutDeniedHtml = await renderStorefrontSsr(
    route: '/checkout/cart_hybrid_1',
    initialGrants: const CapabilityGrants(<String>{}),
  );
  final checkoutAllowedHtml = await renderStorefrontSsr(
    route: '/checkout/cart_hybrid_1',
    initialGrants: const CapabilityGrants(<String>{checkoutAccessCapability}),
  );

  File('${outDir.path}/index.html').writeAsStringSync(indexHtml);
  File('${outDir.path}/catalog.html').writeAsStringSync(catalogHtml);
  File('${outDir.path}/checkout_denied.html')
      .writeAsStringSync(checkoutDeniedHtml);
  File('${outDir.path}/checkout_allowed.html')
      .writeAsStringSync(checkoutAllowedHtml);
  File('${outDir.path}/island_loader.js')
      .writeAsStringSync(hybridIslandLoaderJs);

  stdout.writeln('Rendered hybrid SSR artifacts to ${outDir.path}:');
  for (final name in const <String>[
    'index.html',
    'catalog.html',
    'checkout_denied.html',
    'checkout_allowed.html',
    'island_loader.js',
  ]) {
    final file = File('${outDir.path}/$name');
    stdout.writeln('  - $name (${file.lengthSync()} bytes)');
  }
}
