/// Pure-Dart typed navigation graph model (M17.1).
///
/// Specs are const data: matching, locate(), validate(), and prefetch planning
/// run against them before any deferred chunk is loaded.
///
/// See .context/docs/plans/m17-m18-navigation-graph.plan.md sections 2-4.

library;

import 'annotations.dart';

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

/// Supported parameter types. Sealed so adding RegexParam (or others) is an
/// exhaustive-switch change. Never part of the INV-06 surface.
///
/// Existing call sites that used the enum values continue to work via the
/// static constants [string], [integer], and [uuid].
sealed class ParamType {
  const ParamType();

  /// Any non-empty string.
  static const string = StringParam();

  /// Integer (optional leading minus).
  static const integer = IntegerParam();

  /// Canonical UUID (lowercased on bind).
  static const uuid = UuidParam();
}

/// Any non-empty string.
final class StringParam extends ParamType {
  const StringParam();

  @override
  bool operator ==(Object other) => other is StringParam;
  @override
  int get hashCode => 0;
  @override
  String toString() => 'ParamType.string';
}

/// Integer (optional leading minus).
final class IntegerParam extends ParamType {
  const IntegerParam();

  @override
  bool operator ==(Object other) => other is IntegerParam;
  @override
  int get hashCode => 1;
  @override
  String toString() => 'ParamType.integer';
}

/// Canonical UUID (lowercased on bind).
final class UuidParam extends ParamType {
  const UuidParam();

  @override
  bool operator ==(Object other) => other is UuidParam;
  @override
  int get hashCode => 2;
  @override
  String toString() => 'ParamType.uuid';
}

/// Custom regular expression. Pattern is validated at composition time.
///
/// The matched raw segment is bound as a `String` when [pattern] matches.
final class RegexParam extends ParamType {
  /// Dart regular expression source (compiled with [RegExp.hasMatch]).
  final String pattern;

  const RegexParam(this.pattern);

  @override
  bool operator ==(Object other) =>
      other is RegexParam && other.pattern == pattern;
  @override
  int get hashCode => pattern.hashCode;
  @override
  String toString() => 'RegexParam($pattern)';
}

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

/// Emits a page on the stack.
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

  /// Capabilities masked (stripped from the effective grant set) when crossing
  /// this mount edge.
  final Set<String> maskCaps;

  /// Capabilities explicitly denied when crossing this mount edge.
  final Set<String> deniedCaps;

  const MountNodeSpec({
    required super.id,
    super.parent,
    super.requiredCaps,
    required this.addressId,
    this.maskCaps = const {},
    this.deniedCaps = const {},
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
/// unions requiredCaps, emits no page. Childless groups are a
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

/// Hosts a nested navigator with its own restoration scope.
/// Emits no outer RouteFrame; children form an independent back stack.
/// Nested RestorableMicroState scopes are keyed by this node's NodeKey.
/// Adding this sealed leaf forces exhaustive switches (INV-03).
///
/// Runtime note (M18.1): the pure matcher treats a shell like a group for
/// segment consumption. The host router must render a nested Navigator for
/// the shell's subtree and key its restoration bucket by the shell's NodeKey.
final class ShellNodeSpec extends MicroNodeSpec {
  /// Optional segments this shell consumes before its children.
  final List<PathSegment> segments;

  const ShellNodeSpec({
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
enum FacetdLoadPolicy { onDemand, eager, prefetchWhenIdle }

/// Per-MFE descriptor: const, pure Dart, eagerly imported by the host.
final class FacetdGraphDescriptor {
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

  final FacetdLoadPolicy defaultPolicy;

  const FacetdGraphDescriptor({
    required this.mfeId,
    required this.moduleUri,
    this.requires = const {},
    this.intents = const {},
    required this.nodes,
    this.defaultPolicy = FacetdLoadPolicy.onDemand,
  });
}

// ---------------------------------------------------------------------------
// Identity & match results (pure data; runtime frames live in facetd_flutter)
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

/// One resolved page frame in a [MatchedChain].
final class MatchedFrame {
  final NodeKey key;
  final String concreteLocation;
  final Map<String, Object?> pathParams;
  final MicroNodeSpec spec;
  final String? ownerMfeId;

  const MatchedFrame({
    required this.key,
    required this.concreteLocation,
    this.pathParams = const {},
    required this.spec,
    this.ownerMfeId,
  });
}

/// Result of a pure synchronous match.
sealed class MatchResult {
  const MatchResult();
}

final class MatchedChain extends MatchResult {
  /// Pages only, root to leaf. Groups and mounts are visited but are not frames.
  final List<NodeKey> frames;

  /// Resolved metadata for each page frame in [frames], root to leaf.
  final List<MatchedFrame> resolvedFrames;

  /// Every node entered, including groups and mounts.
  final List<NodeKey> visited;

  final Map<String, Object?> params;

  /// Union of requiredCaps along the chain (monotonic).
  final Set<String> requiredCaps;
  const MatchedChain({
    required this.frames,
    this.resolvedFrames = const [],
    this.visited = const [],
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

/// Matching aborted because [limit] search states were evaluated.
final class MatchBudgetExceeded extends MatchResult {
  final int limit;
  const MatchBudgetExceeded(this.limit);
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

/// A [RegexParam] whose pattern is not a valid Dart regular expression.
final class InvalidRegexParam extends MicroGraphError {
  final String nodeId;
  final String pattern;
  const InvalidRegexParam(this.nodeId, this.pattern);
  @override
  String toString() => 'InvalidRegexParam($nodeId, $pattern)';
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
  const GraphValidation({this.errors = const [], this.warnings = const []});

  bool get isClean => errors.isEmpty;
  bool get hasWarnings => warnings.isNotEmpty;
}

// ---------------------------------------------------------------------------
// ACL (capability grant model; monotonic restriction)
// ---------------------------------------------------------------------------

/// Capabilities granted to a scope or collected at the composition root.
///
/// [denied] entries take precedence over [caps] for the same capability
/// (deny-override, M18.4). Grants are read at resolution time; reactive
/// re-evaluation of the current stack is performed by the router when
/// this set changes.
final class CapabilityGrants {
  final Set<String> caps;

  /// Explicit denies. Override grants for the same capability.
  final Set<String> denied;

  const CapabilityGrants(this.caps, {this.denied = const {}});
}

/// Result of a static capability check. Decided before any chunk is loaded.
sealed class AclDecision {
  const AclDecision();
}

/// Every capability required by the matched chain was granted.
final class Granted extends AclDecision {
  const Granted();
}

/// [missing] capabilities were required and not granted, or [explicitlyDenied]
/// capabilities were explicitly denied by a mount or scoped grant.
final class Denied extends AclDecision {
  final Set<String> missing;
  final Set<String> explicitlyDenied;
  const Denied(this.missing, {this.explicitlyDenied = const {}});

  @override
  String toString() => explicitlyDenied.isEmpty
      ? 'Denied($missing)'
      : 'Denied($missing, explicitlyDenied: $explicitlyDenied)';
}
