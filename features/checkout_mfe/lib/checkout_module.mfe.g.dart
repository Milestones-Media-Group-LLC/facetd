// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

part of 'checkout_module.dart';

// **************************************************************************
// MicroModuleGenerator
// **************************************************************************

class $CheckoutModuleFederation implements MicroAppModule {
  /// Module-level scope shared by every route of this MFE; each mounted
  /// route receives `scope.createChildScope()` so popping a route only
  /// disposes route-level resources (INV-05).
  final MicroScope scope;
  $CheckoutModuleFederation(this.scope) {
    assert(() {
      const expected = <String>['checkoutPage'];
      for (final id in expected) {
        if (!builders.containsKey(id)) {
          throw StateError('builders map is missing node "$id".');
        }
      }
      return true;
    }());
  }

  static const String mfeId = 'checkout';
  static const Map<String, String> contractRequirements = {};
  static const List<String> routePatterns = ['/checkout/:cartId'];
  static const Map<String, MicroTransition> routeTransitions = {
    '/checkout/:cartId': MicroTransition.native,
  };

  static final Map<String, MicroRouteBuilder> builders = {
    'checkoutPage': (context, params) => CheckoutModule.checkoutPage(
      context,
      params['cartId'] as String,
      fault: (params['fault'] as bool?) ?? false,
    ),
  };

  @override
  void registerOnBus(MicroContractBus bus) {
    CheckoutModule.onRegister(bus);
  }

  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')
  @override
  Widget? handleRoute(String path, BuildContext context) {
    final uri = Uri.parse(path);
    final normalizedPath = uri.path;

    final match0 = RegExp(
      r'^/checkout/(?<cartId>[^/?#]+)/?$',
    ).firstMatch(normalizedPath);
    if (match0 != null) {
      final cartId = match0.namedGroup('cartId') ?? '';
      final fault =
          (uri.queryParameters['fault'] ?? '').toLowerCase() == 'true';
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/checkout/:cartId',
        child: Builder(
          builder: (context) =>
              CheckoutModule.checkoutPage(context, cartId, fault: fault),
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

    final match0 = RegExp(
      r'^/checkout/(?<cartId>[^/?#]+)/?$',
    ).firstMatch(normalizedPath);
    if (match0 != null) {
      final cartId = match0.namedGroup('cartId') ?? '';
      final fault =
          (uri.queryParameters['fault'] ?? '').toLowerCase() == 'true';
      return MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (context) => MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/checkout/:cartId',
          child: Builder(
            builder: (context) =>
                CheckoutModule.checkoutPage(context, cartId, fault: fault),
          ),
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

    final match0 = RegExp(
      r'^/checkout/(?<cartId>[^/?#]+)/?$',
    ).firstMatch(normalizedPath);
    if (match0 != null) {
      final cartId = match0.namedGroup('cartId') ?? '';
      final fault =
          (uri.queryParameters['fault'] ?? '').toLowerCase() == 'true';
      return MicroPage<Object?>(
        key: key,
        name: name,
        arguments: settings.arguments,
        restorationId: restorationId ?? 'checkout:$name',
        transition: MicroTransition.native,
        child: MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/checkout/:cartId',
          child: Builder(
            builder: (context) =>
                CheckoutModule.checkoutPage(context, cartId, fault: fault),
          ),
        ),
      );
    }
    return null;
  }
}
