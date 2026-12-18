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
  static const Set<String> nodeIds = {'checkoutPage'};
  static final RegExp _routeRegex0 = RegExp(
    r'^/checkout/(?<cartId>[^/?#]+)/?$',
  );

  @override
  late final Map<String, MicroRouteBuilder> builders = {
    'checkoutPage': (context, params) {
      final raw0 = params['cartId'];
      final cartId = raw0?.toString() ?? '';
      final raw1 = params['fault'];
      final fault =
          (raw1 is bool
              ? raw1
              : switch (raw1?.toString().toLowerCase()) {
                  'true' => true,
                  'false' => false,
                  _ => null,
                }) ??
          false;
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/checkout/:cartId',
        fallbackBuilder: scope
            .maybeGet<MicroBoundaryDefaults>()
            ?.fallbackBuilder,
        localeOverride: scope.maybeGet<MicroBoundaryDefaults>()?.localeOverride,
        child: Builder(
          builder: (context) =>
              CheckoutModule.checkoutPage(context, cartId, fault: fault),
        ),
      );
    },
  };

  @override
  void registerOnBus(MicroContractBus bus) {
    CheckoutModule.onRegister(bus);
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
          fallbackBuilder: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.fallbackBuilder,
          localeOverride: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.localeOverride,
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
