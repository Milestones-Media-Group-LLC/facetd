// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

part of 'storefront_catalog_module.dart';

// **************************************************************************
// JasprMicroModuleGenerator
// **************************************************************************

// Generated Jaspr federation for StorefrontCatalogModule.
class $StorefrontCatalogModuleFederation implements JasprMicroModule {
  /// Module-level scope shared by every route of this MFE.
  /// Each mounted route receives `scope.createChildScope()`
  /// so popping a route only disposes route-level resources.
  final MicroScope scope;
  $StorefrontCatalogModuleFederation(this.scope);

  static const String mfeId = 'storefront_catalog';
  static const Map<String, String> contractRequirements = {
    'catalog': '^1.1.0',
    'checkout': '^1.1.0',
  };
  static const List<String> routePatterns = [
    '/catalog',
    '/catalog/product/:productId',
  ];
  static const Set<String> nodeIds = {'catalogPage', 'productDetailPage'};

  @override
  late final Map<String, JasprRouteBuilder> builders = {
    'catalogPage': (context, params) {
      return JasprMicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/catalog',
        builder: (context) => StorefrontCatalogModule.catalogPage(context),
      );
    },
    'productDetailPage': (context, params) {
      final raw0 = params['productId'];
      final productId = raw0?.toString() ?? '';
      return JasprMicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/catalog/product/:productId',
        builder: (context) =>
            StorefrontCatalogModule.productDetailPage(context, productId),
      );
    },
  };

  @override
  void registerOnBus(MicroContractBus bus) {
    StorefrontCatalogModule.onRegister(bus, scope);
  }
}
