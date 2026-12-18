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
  static const Set<String> nodeIds = {'catalogPage', 'productPage'};
  static final RegExp _routeRegex0 = RegExp(r'^/catalog/?$');
  static final RegExp _routeRegex1 = RegExp(
    r'^/catalog/product/(?<productId>[^/?#]+)/?$',
  );

  @override
  late final Map<String, MicroRouteBuilder> builders = {
    'catalogPage': (context, params) {
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/catalog',
        fallbackBuilder: scope
            .maybeGet<MicroBoundaryDefaults>()
            ?.fallbackBuilder,
        localeOverride: scope.maybeGet<MicroBoundaryDefaults>()?.localeOverride,
        child: Builder(
          builder: (context) => CatalogModule.catalogPage(context),
        ),
      );
    },
    'productPage': (context, params) {
      final raw0 = params['productId'];
      final productId = raw0?.toString() ?? '';
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/catalog/product/:productId',
        fallbackBuilder: scope
            .maybeGet<MicroBoundaryDefaults>()
            ?.fallbackBuilder,
        localeOverride: scope.maybeGet<MicroBoundaryDefaults>()?.localeOverride,
        child: Builder(
          builder: (context) => CatalogModule.productPage(context, productId),
        ),
      );
    },
  };

  @override
  void registerOnBus(MicroContractBus bus) {
    CatalogModule.onRegister(bus, scope);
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

    final match0 = _routeRegex0.firstMatch(normalizedPath);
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
          fallbackBuilder: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.fallbackBuilder,
          localeOverride: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.localeOverride,
          child: Builder(
            builder: (context) => CatalogModule.catalogPage(context),
          ),
        ),
      );
    }
    final match1 = _routeRegex1.firstMatch(normalizedPath);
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
          fallbackBuilder: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.fallbackBuilder,
          localeOverride: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.localeOverride,
          child: Builder(
            builder: (context) => CatalogModule.productPage(context, productId),
          ),
        ),
      );
    }
    return null;
  }
}
