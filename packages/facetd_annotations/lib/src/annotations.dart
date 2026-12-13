import 'package:meta/meta_meta.dart';

/// Indicates how an MFE route should transition when presented.
enum MicroTransition {
  /// The default transition (e.g., slide from right on iOS, fade/scale on Android).
  native,

  /// A fade transition.
  fade,

  /// A modal bottom sheet transition.
  modal,

  /// No transition animation.
  none,
}

/// Annotation indicating a class is a MicroFrontend module definition.
///
/// The annotated class may optionally declare a static hook
/// `static void onRegister(MicroContractBus bus)` or
/// `static void onRegister(MicroContractBus bus, MicroScope scope)`; the
/// generated `$<ClassName>Federation.registerOnBus` invokes it so the MFE can
/// register its own intent handlers and event listeners (optionally reading
/// scoped dependencies from its `MicroScope`) on initialization.
@Target({TargetKind.classType})
class MicroFrontend {
  /// The unique string identifier for this MFE.
  final String id;

  /// Dart import URI of the generated design token library consumed by the
  /// sandbox harness (must expose `FacetdDesignTokens` and the sealed token
  /// classes). Override when the token package or output file differs.
  final String tokensImport;

  /// Contract name → semver constraint this MFE was built against, e.g.
  /// `{'checkout': '^1.0.0'}`. Emitted as the generated federation's
  /// `contractRequirements`; the host refuses to load the MFE when its linked
  /// contract versions do not satisfy them.
  final Map<String, String> requires;

  const MicroFrontend(
    this.id, {
    this.tokensImport =
        'package:facetd_tokens_flutter/tokens/default.tokens.g.dart',
    this.requires = const {},
  });
}

/// Annotation marking a renderer-specific MFE shell class that compiles a
/// pure-Dart `@MicroFrontend` [source] feature definition into a Flutter or
/// Jaspr module, graph descriptor, and sandbox harness.
@Target({TargetKind.classType})
class MicroFrontendTarget {
  /// The pure-Dart `@MicroFrontend`-annotated feature class to compile.
  final Type source;

  /// Dart import URI of the generated design token library consumed by the
  /// sandbox harness.
  final String tokensImport;

  const MicroFrontendTarget(
    this.source, {
    this.tokensImport =
        'package:facetd_tokens_flutter/tokens/default.tokens.g.dart',
  });
}

/// Library-level annotation declaring a `contracts/*` package's name and
/// semantic version. `facetd_lint` (INV-06) diffs the contract's public surface
/// against its committed `contract.lock.json` and requires a major bump for
/// breaking changes and a minor bump for additive ones.
@Target({TargetKind.library})
class MicroContract {
  /// Contract name referenced by `MicroFrontend.requires`.
  final String name;

  /// Semantic version, mirrored by the contract's `*ContractVersion` constant.
  final String version;

  const MicroContract(this.name, {required this.version});
}

/// Annotation indicating a static method or class acts as a route within a MicroFrontend.
///
/// [parent] names another route's [id] in the same module. Child path segments
/// are relative to that parent when the descriptor is generated. [id] defaults
/// to the method name.
@Target({TargetKind.classType, TargetKind.method})
class MicroRoute {
  /// The path for this route (e.g., '/checkout' or '/product/:id').
  final String path;

  /// The transition to use when navigating to this route.
  final MicroTransition transition;

  /// Stable node id in the generated descriptor and builders map.
  /// Defaults to the annotated method's name when omitted.
  final String? id;

  /// Id of the parent node in this module, or null for a root page.
  final String? parent;

  /// When true, emit a [ShellNodeSpec] instead of a [PageNodeSpec].
  /// A shell hosts a nested navigator and emits no outer frame.
  final bool shell;

  /// Static ACL capabilities required by this route node.
  final Set<String> requiredCaps;

  const MicroRoute(
    this.path, {
    this.transition = MicroTransition.native,
    this.id,
    this.parent,
    this.shell = false,
    this.requiredCaps = const {},
  });
}

/// Annotation indicating a constructor parameter is mapped from a route path segment.
///
/// Route paths support three segment forms:
///  * `:name`  — required segment matched by [pattern] (default `[^/?#]+`,
///    or `-?\d+` / `-?\d+(\.\d+)?` / `true|false` inferred from `int`,
///    `double` and `bool` parameter types).
///  * `:name?` — optional trailing segment; the Dart parameter must be nullable
///    or carry a default value.
///  * `*name`  — catch-all wildcard capturing the rest of the path.
@Target({TargetKind.parameter})
class PathParam {
  /// The name of the path parameter (e.g., 'id' for '/product/:id').
  final String? name;

  /// Optional regular expression (without anchors or capture groups) that the
  /// path segment must satisfy, e.g. `r'\d+'` or `r'[a-z]{2}'`.
  final String? pattern;

  const PathParam([this.name, this.pattern]);
}

/// Annotation indicating a constructor parameter is mapped from a query string parameter.
@Target({TargetKind.parameter})
class QueryParam {
  /// The name of the query parameter.
  final String? name;

  const QueryParam([this.name]);
}
