import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_runtime/mfe_runtime.dart';

/// Builds the component for one navigation-graph node.
///
/// [params] holds path parameters bound by the matcher, plus the resolved
/// URI's query parameters. Generated federations pass declared query
/// parameters through the same map.
typedef JasprRouteBuilder =
    Component Function(BuildContext context, Map<String, Object?> params);

/// Loads a deferred Jaspr library (`deferred as library; library.loadLibrary`).
typedef JasprLibraryLoader = Future<void> Function();

/// Constructs a generated federation once its library has loaded.
typedef JasprModuleBuilder = JasprMicroModule Function(MicroScope scope);

/// A module that registers one Jaspr MicroFrontend on the shared bus.
abstract class JasprMicroModule {
  /// Registers intent handlers and dependencies for this module.
  void registerOnBus(MicroContractBus bus);

  /// Node-id keyed route builders for composed-graph dispatch.
  Map<String, JasprRouteBuilder> get builders;
}

/// Decides whether navigation into a federated route may proceed.
///
/// Guards run before the deferred library is fetched, so a rejected route
/// never pays the download cost.
abstract class JasprRouteGuard {
  const JasprRouteGuard();

  /// Whether [location] may be activated.
  FutureOr<bool> canActivate(String location);

  /// Rendered in place of the MFE when [canActivate] returned `false`.
  Component buildRejected(BuildContext context, String location) {
    return div(
      const [Component.text('Route blocked')],
      classes: 'mfe-route-blocked',
      attributes: const {'role': 'alert'},
    );
  }
}

/// Convenience [JasprRouteGuard] backed by a predicate.
class CallbackJasprRouteGuard extends JasprRouteGuard {
  final FutureOr<bool> Function(String location) _predicate;
  final Component Function(BuildContext context, String location)?
  _rejectedBuilder;

  const CallbackJasprRouteGuard(
    FutureOr<bool> Function(String location) predicate, {
    Component Function(BuildContext context, String location)? rejectedBuilder,
  }) : _predicate = predicate,
       _rejectedBuilder = rejectedBuilder;

  @override
  FutureOr<bool> canActivate(String location) => _predicate(location);

  @override
  Component buildRejected(BuildContext context, String location) {
    final builder = _rejectedBuilder;
    if (builder != null) return builder(context, location);
    return super.buildRejected(context, location);
  }
}

/// Navigation graph installed on [JasprFederationRegistry.composition].
///
/// [evaluate] reads capability grants at resolution time, before a chunk load.
abstract interface class JasprMicroComposition {
  /// Host descriptor first, then mounted MFEs.
  List<MfeGraphDescriptor> get descriptors;

  MfeGraphDescriptor get host;

  Map<String, String> get addressBindings;

  Map<String, JasprRouteBuilder> get hostBuilders;

  /// Configurators invoked when acquiring a mount-edge [MicroScope].
  Map<NodeKey, MicroScopeConfigurator> get mountScopes;

  /// Configurators invoked when acquiring a shell-node [MicroScope].
  Map<NodeKey, MicroScopeConfigurator> get shellScopes;

  /// Static ACL for [chain]. Missing caps deny the page before load.
  AclDecision evaluate(MatchedChain chain);

  /// Owning MFE id, or `null` when [node] is a host node.
  String? mfeIdOf(NodeKey node);

  /// Canonical mount, else the single param-satisfiable mount.
  NodeKey locate(String addressId, {Map<String, Object?> params});
}
