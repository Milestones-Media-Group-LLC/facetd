/// Pure-Dart typed navigation graph model (M17.1).
///
/// Specs are const data: matching, locate(), validate(), and prefetch planning
/// run against them before any deferred chunk is loaded.
///
/// See .air/plans/m17-m18-navigation-graph.plan.md §2–§4.

library;

import 'package:meta/meta.dart';

// ---------------------------------------------------------------------------
// Path segments
// ---------------------------------------------------------------------------

/// Typed path segment used in node patterns.
sealed class PathSegment {
  const PathSegment();
}

/// Literal path segment (e.g. `"catalog"`).
final class LiteralSegment extends PathSegment {
  final String value;
  const LiteralSegment(this.value);

  @override
  bool operator ==(Object other) =>
      other is LiteralSegment && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() => 'LiteralSegment($value)';
}

/// Parameter segment (e.g. `:productId`).
final class ParamSegment extends PathSegment {
  final String name;
  final ParamType type;
  const ParamSegment(this.name, {this.type = ParamType.string});

  @override
  bool operator ==(Object other) =>
      other is ParamSegment && other.name == name && other.type == type;
  @override
  int get hashCode => Object.hash(name, type);
  @override
  String toString() => 'ParamSegment($name, $type)';
}

/// Supported parameter types. Regex conversion is deferred to M18.
enum ParamType { string, integer, uuid }

// ---------------------------------------------------------------------------
// Node specs (const, pure Dart)
// ---------------------------------------------------------------------------

/// One navigation node. Sealed so new variants (Shell, Recursive, …) force
/// exhaustive switches.
sealed class MicroNodeSpec {
  /// Stable id, e.g. `'catalog.product'`.
  final String id;

  /// Ancestry edge within the same descriptor. `null` = subtree root.
  final String? parent;

  /// Static ACL: capabilities required from this node downward.
  final Set<String> requiredCaps;

  const MicroNodeSpec({
    required this.id,
    this.parent,
    this.requiredCaps = const {},
  });
}

/// Emits a [RouteFrame] (a page on the stack).
final class PageNodeSpec extends MicroNodeSpec {
  final List<PathSegment> segments;
  final MicroTransition transition;
  /// Default: full location (preserves M15 restoration behavior).
  final String? restorationPrefix;

  const PageNodeSpec({
    required super.id,
    super.parent,
    super.requiredCaps,
    required this.segments,
    this.transition = MicroTransition.native,
    this.restorationPrefix,
  });
}

/// Cross-MFE edge. Consumes no segments; splices the target descriptor.
final class MountNodeSpec extends MicroNodeSpec {
  /// Contract-exported address id, e.g. `'checkout.cart'`.
  final String addressId;

  const MountNodeSpec({
    required super.id,
    super.parent,
    super.requiredCaps,
    required this.addressId,
  });
}

/// Path rewrite. Never emits a frame; may not have children.
final class RedirectNodeSpec extends MicroNodeSpec {
  final List<PathSegment> segments;
  final String toNodeId;

  const RedirectNodeSpec({
    required super.id,
    super.parent,
    super.requiredCaps,
    required this.segments,
    required this.toNodeId,
  });
}

/// Frame-less grouping. Consumes zero or more segments, binds params,
/// unions requiredCaps, emits **no** RouteFrame. Childless groups are a
/// liveness warning, not an error. Participates in the progress invariant.
final class GroupNodeSpec extends MicroNodeSpec {
  /// May be empty (pure caps / grouping wrapper).
  final List<PathSegment> segments;

  const GroupNodeSpec({
    required super.id,
    super.parent,
    super.requiredCaps,
    this.segments = const [],
  });
}

// ---------------------------------------------------------------------------
// Descriptor
// ---------------------------------------------------------------------------

/// Load policy for an MFE. PrefetchNear is M18.
enum MfeLoadPolicy { onDemand, eager, prefetchWhenIdle }

/// Per-MFE descriptor: const, pure Dart, eagerly imported by the host.
final class MfeGraphDescriptor {
  final String mfeId;

  /// Defining module library, e.g.
  /// `'package:catalog_mfe/catalog_module.dart'`.
  /// Host builder derives the deferred import from this string.
  final String moduleUri;

  /// Contract name → semver constraint (INV-06).
  final Map<String, String> requires;

  /// Owned intents as **const type literals** (not strings — Type.toString()
  /// is minified by dart2js).
  final Set<Type> intents;

  final List<MicroNodeSpec> nodes;

  final MfeLoadPolicy defaultPolicy;

  const MfeGraphDescriptor({
    required this.mfeId,
    required this.moduleUri,
    this.requires = const {},
    this.intents = const {},
    required this.nodes,
    this.defaultPolicy = MfeLoadPolicy.onDemand,
  });
}

// ---------------------------------------------------------------------------
// Identity & match results (pure data; runtime frames live in mfe_core)
// ---------------------------------------------------------------------------

/// Composed-graph node identity: (mount-instance path, nodeId).
/// Same descriptor mounted twice yields distinct keys.
final class NodeKey {
  final String mountPath;
  final String nodeId;
  const NodeKey(this.mountPath, this.nodeId);

  @override
  bool operator ==(Object other) =>
      other is NodeKey &&
      other.mountPath == mountPath &&
      other.nodeId == nodeId;
  @override
  int get hashCode => Object.hash(mountPath, nodeId);
  @override
  String toString() => 'NodeKey($mountPath, $nodeId)';
}

/// Result of a pure synchronous match.
sealed class MatchResult {
  const MatchResult();
}

final class MatchedChain extends MatchResult {
  /// Root → leaf. The deep-link back stack.
  final List<NodeKey> frames;
  final Map<String, Object?> params;
  /// Union of requiredCaps along the chain (monotonic).
  final Set<String> requiredCaps;
  const MatchedChain({
    required this.frames,
    this.params = const {},
    this.requiredCaps = const {},
  });
}

final class NoMatch extends MatchResult {
  const NoMatch();
}

final class RedirectTo extends MatchResult {
  final Uri location;
  const RedirectTo(this.location);
}

// ---------------------------------------------------------------------------
// Validation (errors fail the build; warnings are reported)
// ---------------------------------------------------------------------------

/// Soundness violations. Fail codegen / debug assert.
sealed class MicroGraphError {
  const MicroGraphError();
}

final class IdClash extends MicroGraphError {
  final String id;
  const IdClash(this.id);
  @override
  String toString() => 'IdClash($id)';
}

final class DanglingAddress extends MicroGraphError {
  final String addressId;
  const DanglingAddress(this.addressId);
  @override
  String toString() => 'DanglingAddress($addressId)';
}

/// Progress invariant: a cycle composed entirely of zero-consumption nodes
/// (mounts, empty groups) can never reduce the remaining path.
final class NonConsumingCycle extends MicroGraphError {
  final List<String> cycle;
  const NonConsumingCycle(this.cycle);
  @override
  String toString() => 'NonConsumingCycle($cycle)';
}

/// Redirects reset the measure, so consumption bounds nothing.
final class RedirectCycle extends MicroGraphError {
  final List<String> cycle;
  const RedirectCycle(this.cycle);
  @override
  String toString() => 'RedirectCycle($cycle)';
}

/// Explicitly canonical mount whose path needs params the address lacks.
final class ParamMismatch extends MicroGraphError {
  final String addressId;
  const ParamMismatch(this.addressId);
  @override
  String toString() => 'ParamMismatch($addressId)';
}

/// Liveness findings. Reported, never fatal.
sealed class MicroGraphWarning {
  const MicroGraphWarning();
}

final class ShadowedNode extends MicroGraphWarning {
  final String nodeId;
  const ShadowedNode(this.nodeId);
  @override
  String toString() => 'ShadowedNode($nodeId)';
}

final class UnreachableChild extends MicroGraphWarning {
  final String nodeId;
  const UnreachableChild(this.nodeId);
  @override
  String toString() => 'UnreachableChild($nodeId)';
}

final class ChildlessGroup extends MicroGraphWarning {
  final String nodeId;
  const ChildlessGroup(this.nodeId);
  @override
  String toString() => 'ChildlessGroup($nodeId)';
}

final class AmbiguousLocate extends MicroGraphWarning {
  final String addressId;
  const AmbiguousLocate(this.addressId);
  @override
  String toString() => 'AmbiguousLocate($addressId)';
}

/// Result of [validate].
final class GraphValidation {
  final List<MicroGraphError> errors;
  final List<MicroGraphWarning> warnings;
  const GraphValidation({
    this.errors = const [],
    this.warnings = const [],
  });

  bool get isClean => errors.isEmpty;
  bool get hasWarnings => warnings.isNotEmpty;
}

// ---------------------------------------------------------------------------
// Pure functions (stubs + scaffolding — full iterative matcher next)
// ---------------------------------------------------------------------------

/// Synchronous pure match over const specs. Iterative; mount splicing is
/// M17.1 core. Returns before any chunk is loaded.
MatchResult match(
  List<MfeGraphDescriptor> descriptors,
  Uri location, {
  Map<String, String> addressBindings = const {},
}) {
  // TODO(M17.1): iterative matcher with mount-instance NodeKey identity.
  // For now return NoMatch so the type is usable and tests can lock the API.
  return const NoMatch();
}

/// Canonical → unique-satisfiable → typed AmbiguousLocate error.
NodeKey locate(
  List<MfeGraphDescriptor> descriptors,
  String addressId, {
  Map<String, Object?> params = const {},
  Map<String, String> addressBindings = const {},
}) {
  // TODO(M17.1): implement canonical / unique-satisfiable / AmbiguousLocate.
  throw UnimplementedError('locate($addressId)');
}

/// Composition-time validation. Errors fail the build; warnings are reported.
GraphValidation validate(
  List<MfeGraphDescriptor> descriptors, {
  Map<String, String> addressBindings = const {},
}) {
  final errors = <MicroGraphError>[];
  final warnings = <MicroGraphWarning>[];

  // Id clashes within each descriptor
  for (final d in descriptors) {
    final seen = <String>{};
    for (final n in d.nodes) {
      if (!seen.add(n.id)) errors.add(IdClash(n.id));
    }
    // Childless groups
    for (final n in d.nodes) {
      if (n is GroupNodeSpec &&
          d.nodes.where((c) => c.parent == n.id).isEmpty) {
        warnings.add(ChildlessGroup(n.id));
      }
    }
  }

  // TODO(M17.1): NonConsumingCycle (progress invariant), RedirectCycle,
  // DanglingAddress, ParamMismatch, ShadowedNode, UnreachableChild,
  // AmbiguousLocate.

  return GraphValidation(errors: errors, warnings: warnings);
}

// Re-export MicroTransition so graph consumers don't need a second import.
export 'annotations.dart' show MicroTransition;
