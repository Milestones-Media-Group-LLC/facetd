import 'dart:io';

import 'package:facetd_core/facetd_core.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:hybrid_storefront_jaspr/island_loader_js.dart';
import 'package:hybrid_storefront_jaspr/ssr_renderer.dart';

/// Lightweight HTTP server serving live Jaspr SSR routes (`/`, `/catalog`,
/// `/catalog/product/:id`, `/checkout/:cartId`), `/island_loader.js`, and the
/// compiled Flutter Web island static assets under `/island/**`.
Future<void> main(List<String> args) async {
  var port = 8090;
  var islandDirPath = 'apps/hybrid_checkout_island/build/web';

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--port' && i + 1 < args.length) {
      port = int.parse(args[++i]);
    } else if (arg.startsWith('--port=')) {
      port = int.parse(arg.substring('--port='.length));
    } else if (arg == '--island-dir' && i + 1 < args.length) {
      islandDirPath = args[++i];
    } else if (arg.startsWith('--island-dir=')) {
      islandDirPath = arg.substring('--island-dir='.length);
    }
  }

  final islandDir = Directory(islandDirPath);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln(
    'Hybrid Jaspr SSR Storefront listening on http://127.0.0.1:${server.port}',
  );
  stdout.writeln('  Island static dir: ${islandDir.path}');

  await for (final request in server) {
    final path = request.uri.path;
    if (path == '/island_loader.js') {
      request.response.headers.contentType = ContentType(
        'application',
        'javascript',
        charset: 'utf-8',
      );
      request.response.write(hybridIslandLoaderJs);
      await request.response.close();
      continue;
    }

    if (path == '/island' || path.startsWith('/island/')) {
      final rel = path == '/island' || path == '/island/'
          ? 'index.html'
          : path.substring('/island/'.length);
      final target = File('${islandDir.path}/$rel');
      if (target.existsSync()) {
        request.response.headers.contentType = _contentTypeFor(rel);
        await request.response.addStream(target.openRead());
      } else {
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('Island asset not found: $rel');
      }
      await request.response.close();
      continue;
    }

    final denyCheckout = request.uri.queryParameters['deny'] == 'checkout';
    final grants = denyCheckout
        ? const CapabilityGrants(<String>{})
        : const CapabilityGrants(<String>{checkoutAccessCapability});

    final html = await renderStorefrontSsr(route: path, initialGrants: grants);
    request.response.headers.contentType = ContentType.html;
    request.response.write(html);
    await request.response.close();
  }
}

ContentType _contentTypeFor(String path) {
  if (path.endsWith('.html')) return ContentType.html;
  if (path.endsWith('.js')) {
    return ContentType('application', 'javascript', charset: 'utf-8');
  }
  if (path.endsWith('.css')) {
    return ContentType('text', 'css', charset: 'utf-8');
  }
  if (path.endsWith('.json')) return ContentType.json;
  if (path.endsWith('.wasm')) return ContentType('application', 'wasm');
  if (path.endsWith('.png')) return ContentType('image', 'png');
  if (path.endsWith('.svg')) return ContentType('image', 'svg+xml');
  return ContentType.binary;
}
