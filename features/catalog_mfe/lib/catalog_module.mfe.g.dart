// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

part of 'catalog_module.dart';

// **************************************************************************
// MicroModuleGenerator
// **************************************************************************

class $CatalogModuleFederation implements MicroAppModule {
  /// Module-level scope shared by every route of this MFE; each mounted
  /// route receives `scope.createChildScope()` so popping a route only
  /// disposes route-level resources (INV-05).
  final MicroScope scope;
  $CatalogModuleFederation(this.scope) {
    assert(() {
      const expected = <String>['catalogPage', 'productPage'];
      for (final id in expected) {
        if (!builders.containsKey(id)) {
          throw StateError('builders map is missing node "$id".');
        }
      }
      return true;
    }());
  }

  static const String mfeId = 'catalog';
  static const Map<String, String> contractRequirements = {
    'checkout': '^1.0.0',
  };
  static const List<String> routePatterns = [
    '/catalog',
    '/catalog/product/:productId',
  ];
  static const Map<String, MicroTransition> routeTransitions = {
    '/catalog': MicroTransition.fade,
    '/catalog/product/:productId': MicroTransition.modal,
  };

  static final Map<String, MicroRouteBuilder> builders = {
    'catalogPage': (context, params) => CatalogModule.catalogPage(context),
    'productPage': (context, params) =>
        CatalogModule.productPage(context, params['productId'] as String),
  };

  @override
  void registerOnBus(MicroContractBus bus) {
    CatalogModule.onRegister(bus);
  }

  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')
  @override
  Widget? handleRoute(String path, BuildContext context) {
    final uri = Uri.parse(path);
    final normalizedPath = uri.path;

    final match0 = RegExp(r'^/catalog/?$').firstMatch(normalizedPath);
    if (match0 != null) {
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/catalog',
        child: Builder(
          builder: (context) => CatalogModule.catalogPage(context),
        ),
      );
    }
    final match1 = RegExp(
      r'^/catalog/product/(?<productId>[^/?#]+)/?$',
    ).firstMatch(normalizedPath);
    if (match1 != null) {
      final productId = match1.namedGroup('productId') ?? '';
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/catalog/product/:productId',
        child: Builder(
          builder: (context) => CatalogModule.productPage(context, productId),
        ),
      );
    }
    return null;
  }

  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')
  @override
  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    if (name == null) return null;
    final uri = Uri.parse(name);
    final normalizedPath = uri.path;

    final match0 = RegExp(r'^/catalog/?$').firstMatch(normalizedPath);
    if (match0 != null) {
      return PageRouteBuilder<dynamic>(
        settings: settings,
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) => MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/catalog',
          child: Builder(
            builder: (context) => CatalogModule.catalogPage(context),
          ),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      );
    }
    final match1 = RegExp(
      r'^/catalog/product/(?<productId>[^/?#]+)/?$',
    ).firstMatch(normalizedPath);
    if (match1 != null) {
      final productId = match1.namedGroup('productId') ?? '';
      return PageRouteBuilder<dynamic>(
        settings: settings,
        fullscreenDialog: true,
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) => MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/catalog/product/:productId',
          child: Builder(
            builder: (context) => CatalogModule.productPage(context, productId),
          ),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
      );
    }
    return null;
  }

  @override
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    final name = settings.name;
    if (name == null) return null;
    final uri = Uri.parse(name);
    final normalizedPath = uri.path;

    final match0 = RegExp(r'^/catalog/?$').firstMatch(normalizedPath);
    if (match0 != null) {
      return MicroPage<Object?>(
        key: key,
        name: name,
        arguments: settings.arguments,
        restorationId: restorationId ?? 'catalog:$name',
        transition: MicroTransition.fade,
        child: MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/catalog',
          child: Builder(
            builder: (context) => CatalogModule.catalogPage(context),
          ),
        ),
      );
    }
    final match1 = RegExp(
      r'^/catalog/product/(?<productId>[^/?#]+)/?$',
    ).firstMatch(normalizedPath);
    if (match1 != null) {
      final productId = match1.namedGroup('productId') ?? '';
      return MicroPage<Object?>(
        key: key,
        name: name,
        arguments: settings.arguments,
        restorationId: restorationId ?? 'catalog:$name',
        transition: MicroTransition.modal,
        child: MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/catalog/product/:productId',
          child: Builder(
            builder: (context) => CatalogModule.productPage(context, productId),
          ),
        ),
      );
    }
    return null;
  }
}
