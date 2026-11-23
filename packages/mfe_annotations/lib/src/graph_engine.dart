/// Iterative matcher, locate(), validate(), nearbyMfeIds(), and evaluateAcl()
/// for the navigation graph.
///
/// Matching is synchronous and terminating: a state is (mount instance,
/// descriptor, node, remaining segment count). A repeated state along the
/// current branch has made no progress and is abandoned, so a zero-consumption
/// cycle cannot loop forever.
library;

import 'graph.dart';

final _integer = RegExp(r'^-?\d+$');
final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
final _neverMatches = RegExp(r'(?!x)x');
final Map<String, RegExp> _regexCache = <String, RegExp>{};

/// Synchronous pure match. [addressBindings] maps a mount `addressId` to the
/// bound descriptor's `mfeId`.
///
/// When [rootDescriptors] is provided, only root nodes from [rootDescriptors]
/// start top-level matching (while [descriptors] remains the full pool for
/// resolving [MountNodeSpec] targets). When `null`, all [descriptors] act as
/// top-level roots.
///
/// When [mostSpecific] is true, matches are ranked lexicographically by
/// matched segment specificity left-to-right (`LiteralSegment` = 3,
/// `IntegerParam`/`UuidParam`/`RegexParam` = 2, `StringParam` = 1; ties broken
/// by more segments consumed, then declaration order). Default is first-match.
///
/// When [maxStates] is provided, matching aborts and returns
/// [MatchBudgetExceeded] once [maxStates] candidate state evaluations have
/// occurred (or immediately when `maxStates <= 0`). Defaults to `null`
/// (unbounded).
MatchResult match(
  List<MfeGraphDescriptor> descriptors,
  Uri location, {
  Map<String, String> addressBindings = const {},
  bool mostSpecific = false,
  int? maxStates,
  List<MfeGraphDescriptor>? rootDescriptors,
}) {
  if (maxStates != null && maxStates <= 0) {
    return MatchBudgetExceeded(maxStates);
  }
  final index = _Index(
    descriptors,
    addressBindings,
    extraDescriptors: rootDescriptors,
  );
  final segments = _segmentsOf(location);
  final search = _MatchSearch(
    index,
    segments,
    location,
    maxStates: maxStates,
    mostSpecific: mostSpecific,
    rootDescriptors: rootDescriptors ?? descriptors,
  );
  if (!mostSpecific) {
    final found = search.runFirst();
    if (search.budgetExceeded) return MatchBudgetExceeded(maxStates!);
    return found ?? const NoMatch();
  }
  final best = search.runBest();
  if (search.budgetExceeded) return MatchBudgetExceeded(maxStates!);
  return best ?? const NoMatch();
}

/// Canonical mount, else the single param-satisfiable mount, else throws
/// [AmbiguousLocate]. A canonical mount that cannot bind [params] throws
/// [ParamMismatch]. An unknown address throws [DanglingAddress].
///
/// When [via] is supplied, only mounts whose [NodeKey] equals [via] are
/// considered. If none remain, throws [DanglingAddress].
NodeKey locate(
  List<MfeGraphDescriptor> descriptors,
  String addressId, {
  Map<String, Object?> params = const {},
  Map<String, String> addressBindings = const {},
  Set<NodeKey> canonicalMounts = const {},
  NodeKey? via,
}) {
  var sites = _staticSites(descriptors, addressBindings)
      .where((site) => site.mount != null && site.mount!.addressId == addressId)
      .toList();
  if (via != null) {
    // Exact NodeKey match only. Two mounts of the same address can share an
    // empty mountPath; matching on path alone is not a disambiguation.
    sites = sites.where((site) => site.key == via).toList();
  }
  if (sites.isEmpty) throw DanglingAddress(addressId);

  bool fits(_Site site) => site.paramNames.every(params.containsKey);

  final canonical = sites.where((site) => canonicalMounts.contains(site.key));
  if (canonical.isNotEmpty) {
    final chosen = canonical.first;
    if (!fits(chosen)) throw ParamMismatch(addressId);
    return chosen.key;
  }

  final satisfiable = sites.where(fits).toList();
  if (satisfiable.length == 1) return satisfiable.single.key;
  if (satisfiable.isEmpty) throw ParamMismatch(addressId);
  throw AmbiguousLocate(addressId);
}

/// Concrete URL for [node]. Mounts append the bound root's own segments so
/// `match(pathFor(locate(...)))` enters that mount. Returns null when a
/// required param is missing from [params].
String? pathFor(
  List<MfeGraphDescriptor> descriptors,
  NodeKey node, {
  Map<String, Object?> params = const {},
  Map<String, String> addressBindings = const {},
}) {
  final sites = _staticSites(descriptors, addressBindings);
  for (final site in sites) {
    if (site.key != node) continue;
    final rendered = _render(site.pattern, params);
    if (rendered == null) return null;
    final mount = site.mount;
    if (mount == null) return rendered;
    final target = _bound(descriptors, addressBindings, mount.addressId);
    if (target == null) return rendered;
    final roots = target.nodes.where((n) => n.parent == null).toList();
    if (roots.isEmpty) return rendered;
    final extra = _render(_ownSegments(roots.first), params);
    if (extra == null) return null;
    if (extra == '/') return rendered;
    if (rendered == '/') return extra;
    return '$rendered$extra';
  }
  return null;
}

/// Returns distinct target `mfeId`s reachable within [hops] outbound
/// [MountNodeSpec] edges from [activeNode] (through [PageNodeSpec],
/// [GroupNodeSpec], and [ShellNodeSpec] children/siblings), excluding
/// [activeNode]'s own descriptor.
Set<String> nearbyMfeIds(
  List<MfeGraphDescriptor> descriptors,
  Map<String, String> addressBindings,
  NodeKey activeNode, {
  int hops = 1,
}) {
  if (hops <= 0) return const {};
  final index = _Index(descriptors, addressBindings);

  MfeGraphDescriptor? originDescriptor;
  MicroNodeSpec? originSpec;
  final matches = <(MfeGraphDescriptor, MicroNodeSpec)>[];
  for (final descriptor in descriptors) {
    final spec = index.findNode(descriptor, activeNode.nodeId);
    if (spec != null) matches.add((descriptor, spec));
  }
  if (matches.isEmpty) return const {};
  if (matches.length == 1) {
    (originDescriptor, originSpec) = matches.first;
  } else {
    // Disambiguate using static sites when multiple descriptors share a nodeId.
    for (final site in _staticSites(descriptors, addressBindings)) {
      if (site.key == activeNode) {
        final match = matches.where((m) => m.$1.mfeId == site.mfeId);
        if (match.isNotEmpty) {
          (originDescriptor, originSpec) = match.first;
          break;
        }
      }
    }
    if (originDescriptor == null) {
      (originDescriptor, originSpec) = matches.first;
    }
  }

  final originMfeId = originDescriptor.mfeId;
  final reached = <String>{};

  List<MfeGraphDescriptor> collectOutbound(
    MfeGraphDescriptor descriptor,
    Iterable<MicroNodeSpec> starts,
  ) {
    final targets = <MfeGraphDescriptor>[];
    final visitedNodeIds = <String>{};
    final queue = <MicroNodeSpec>[...starts];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      if (!visitedNodeIds.add(current.id)) continue;
      switch (current) {
        case MountNodeSpec(:final addressId):
          final target = index.bound(addressId);
          if (target != null) targets.add(target);
        case PageNodeSpec() || GroupNodeSpec() || ShellNodeSpec():
          queue.addAll(index.childrenOf(descriptor, current.id));
        case RedirectNodeSpec():
          break;
      }
    }
    return targets;
  }

  final parentId = originSpec!.parent;
  final siblings = parentId == null
      ? index.rootsOf(originDescriptor)
      : index.childrenOf(originDescriptor, parentId);

  var frontier = <MfeGraphDescriptor>[];
  final expandedMfeIds = <String>{originMfeId};
  for (final target in collectOutbound(originDescriptor, [
    originSpec,
    ...siblings,
  ])) {
    if (target.mfeId != originMfeId && reached.add(target.mfeId)) {
      frontier.add(target);
    }
  }

  for (var hop = 2; hop <= hops && frontier.isNotEmpty; hop++) {
    final nextFrontier = <MfeGraphDescriptor>[];
    for (final descriptor in frontier) {
      if (!expandedMfeIds.add(descriptor.mfeId)) continue;
      for (final target in collectOutbound(
        descriptor,
        index.rootsOf(descriptor),
      )) {
        if (target.mfeId != originMfeId && reached.add(target.mfeId)) {
          nextFrontier.add(target);
        }
      }
    }
    frontier = nextFrontier;
  }

  return reached;
}

/// Evaluates static capability ACLs for a matched chain.
///
/// - `held = rootGrants ∪ scopedGrants.caps ∪ visitedMountGrants`
/// - `explicitlyDenied = (held ∩ visitedMountDeniedCaps) ∪ (chain.requiredCaps ∩ scopedGrants.denied)`
/// - `effective = (held \ visitedMountMaskCaps) \ (scopedGrants?.denied ?? {})`
/// - `missing = chain.requiredCaps.difference(effective)`
///
/// Returns `const Granted()` only when `missing.isEmpty && explicitlyDenied.isEmpty`,
/// otherwise `Denied(missing, explicitlyDenied: explicitlyDenied)`.
AclDecision evaluateAcl({
  required MatchedChain chain,
  Set<String> rootGrants = const {},
  CapabilityGrants? scopedGrants,
  Map<NodeKey, Set<String>> mountGrants = const {},
  Map<NodeKey, Set<String>> mountMaskCaps = const {},
  Map<NodeKey, Set<String>> mountDeniedCaps = const {},
}) {
  final visitedMountGrants = <String>{};
  final visitedMountMaskCaps = <String>{};
  final visitedMountDeniedCaps = <String>{};

  for (final key in chain.visited) {
    final grants = mountGrants[key];
    if (grants != null) visitedMountGrants.addAll(grants);
    final masks = mountMaskCaps[key];
    if (masks != null) visitedMountMaskCaps.addAll(masks);
    final denies = mountDeniedCaps[key];
    if (denies != null) visitedMountDeniedCaps.addAll(denies);
  }

  final held = <String>{
    ...rootGrants,
    ...?scopedGrants?.caps,
    ...visitedMountGrants,
  };
  final scopedDenied = scopedGrants?.denied ?? const <String>{};
  final explicitlyDenied = <String>{
    ...held.intersection(visitedMountDeniedCaps),
    ...chain.requiredCaps.intersection(scopedDenied),
  };
  final effective = held
      .difference(visitedMountMaskCaps)
      .difference(scopedDenied);
  final missing = chain.requiredCaps.difference(effective);

  if (missing.isEmpty && explicitlyDenied.isEmpty) {
    return const Granted();
  }
  return Denied(missing, explicitlyDenied: explicitlyDenied);
}

/// Composition-time validation. Errors fail the build; warnings do not.
///
/// [canonicalMounts] marks the explicitly canonical mount instances.
/// [addressParams] is the set of param names each address supplies; a
/// canonical mount whose path needs a name outside that set is a
/// [ParamMismatch]. Addresses omitted from the map are not checked.
GraphValidation validate(
  List<MfeGraphDescriptor> descriptors, {
  Map<String, String> addressBindings = const {},
  Set<NodeKey> canonicalMounts = const {},
  Map<String, Set<String>> addressParams = const {},
}) {
  final errors = <MicroGraphError>[];
  final warnings = <MicroGraphWarning>[];
  final index = _Index(descriptors, addressBindings);

  for (final descriptor in descriptors) {
    final seen = <String>{};
    for (final node in descriptor.nodes) {
      if (!seen.add(node.id)) errors.add(IdClash(node.id));
    }
    final redirects = <String, RedirectNodeSpec>{};
    for (final node in descriptor.nodes) {
      if (node is RedirectNodeSpec) redirects[node.id] = node;
      if (node is GroupNodeSpec &&
          index.childrenOf(descriptor, node.id).isEmpty) {
        warnings.add(ChildlessGroup(node.id));
      }
      final parentId = node.parent;
      if (parentId != null && redirects.containsKey(parentId)) {
        warnings.add(UnreachableChild(node.id));
      }
    }
    warnings.addAll(_shadows(descriptor));
    errors.addAll(_redirectCycles(redirects));
  }

  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      if (node is! MountNodeSpec) continue;
      final target = addressBindings[node.addressId];
      final known = target != null && index.lookup(target) != null;
      if (!known) errors.add(DanglingAddress(node.addressId));
    }
  }

  errors.addAll(_nonConsumingCycles(descriptors, addressBindings));
  errors.addAll(_invalidRegexParams(descriptors));

  final sites = _staticSites(
    descriptors,
    addressBindings,
  ).where((site) => site.mount != null).toList();
  final byAddress = <String, List<_Site>>{};
  for (final site in sites) {
    byAddress.putIfAbsent(site.mount!.addressId, () => []).add(site);
  }
  for (final entry in byAddress.entries) {
    final marked = entry.value.where(
      (site) => canonicalMounts.contains(site.key),
    );
    if (entry.value.length >= 2 && marked.isEmpty) {
      warnings.add(AmbiguousLocate(entry.key));
    }
    final declared = addressParams[entry.key];
    if (declared == null) continue;
    for (final site in marked) {
      if (!site.paramNames.every(declared.contains)) {
        errors.add(ParamMismatch(entry.key));
      }
    }
  }

  return GraphValidation(errors: errors, warnings: warnings);
}

// ---------------------------------------------------------------------------
// Index
// ---------------------------------------------------------------------------

final class _Index {
  _Index(
    this.descriptors,
    this.bindings, {
    List<MfeGraphDescriptor>? extraDescriptors,
  }) {
    for (final descriptor in descriptors) {
      _byMfeId.putIfAbsent(descriptor.mfeId, () => descriptor);
      _indexDescriptor(descriptor);
    }
    if (extraDescriptors != null) {
      for (final descriptor in extraDescriptors) {
        _indexDescriptor(descriptor);
      }
    }
  }

  final List<MfeGraphDescriptor> descriptors;
  final Map<String, String> bindings;
  final Map<String, MfeGraphDescriptor> _byMfeId = {};
  final Map<MfeGraphDescriptor, List<MicroNodeSpec>> _roots = Map.identity();
  final Map<MfeGraphDescriptor, Map<String, List<MicroNodeSpec>>> _children =
      Map.identity();
  final Map<MfeGraphDescriptor, Map<String, MicroNodeSpec>> _nodesById =
      Map.identity();

  void _indexDescriptor(MfeGraphDescriptor descriptor) {
    if (_roots.containsKey(descriptor)) return;
    final roots = <MicroNodeSpec>[];
    final children = <String, List<MicroNodeSpec>>{};
    final byId = <String, MicroNodeSpec>{};
    for (final node in descriptor.nodes) {
      byId.putIfAbsent(node.id, () => node);
      final parent = node.parent;
      if (parent == null) {
        roots.add(node);
      } else {
        children.putIfAbsent(parent, () => []).add(node);
      }
    }
    _roots[descriptor] = roots;
    _children[descriptor] = children;
    _nodesById[descriptor] = byId;
  }

  List<MicroNodeSpec> rootsOf(MfeGraphDescriptor descriptor) =>
      _roots[descriptor] ?? const [];

  List<MicroNodeSpec> childrenOf(MfeGraphDescriptor descriptor, String id) =>
      _children[descriptor]?[id] ?? const [];

  MicroNodeSpec? findNode(MfeGraphDescriptor descriptor, String id) =>
      _nodesById[descriptor]?[id];

  MfeGraphDescriptor? lookup(String mfeId) => _byMfeId[mfeId];

  MfeGraphDescriptor? bound(String addressId) {
    final mfeId = bindings[addressId];
    if (mfeId == null) return null;
    return _byMfeId[mfeId];
  }
}

MfeGraphDescriptor? _bound(
  List<MfeGraphDescriptor> descriptors,
  Map<String, String> bindings,
  String addressId,
) => _Index(descriptors, bindings).bound(addressId);

List<MicroGraphError> _invalidRegexParams(List<MfeGraphDescriptor> descriptors) {
  final errors = <MicroGraphError>[];
  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      for (final segment in _ownSegments(node)) {
        if (segment is! ParamSegment) continue;
        final type = segment.type;
        if (type is! RegexParam) continue;
        try {
          RegExp(type.pattern);
        } on FormatException {
          errors.add(InvalidRegexParam(node.id, type.pattern));
        }
      }
    }
  }
  return errors;
}

List<String> _segmentsOf(Uri location) =>
    location.pathSegments.where((segment) => segment.isNotEmpty).toList();

List<PathSegment> _ownSegments(MicroNodeSpec node) => switch (node) {
  PageNodeSpec(:final segments) => segments,
  GroupNodeSpec(:final segments) => segments,
  RedirectNodeSpec(:final segments) => segments,
  ShellNodeSpec(:final segments) => segments,
  MountNodeSpec() => const [],
};

int _segmentRank(PathSegment segment) => switch (segment) {
  LiteralSegment() => 3,
  ParamSegment(type: IntegerParam() || UuidParam() || RegexParam()) => 2,
  ParamSegment(type: StringParam()) => 1,
};

/// Compares two specificity rank vectors lexicographically left-to-right,
/// breaking ties by more segments consumed.
int _compareRanks(List<int> a, List<int> b) {
  final minLen = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < minLen; i++) {
    final diff = a[i] - b[i];
    if (diff != 0) return diff;
  }
  return a.length - b.length;
}

// ---------------------------------------------------------------------------
// Match
// ---------------------------------------------------------------------------

final class _StateKey {
  const _StateKey(this.mountSegOffset, this.mfeId, this.nodeId, this.segOffset);

  final int mountSegOffset;
  final String mfeId;
  final String nodeId;
  final int segOffset;

  @override
  bool operator ==(Object other) =>
      other is _StateKey &&
      other.mountSegOffset == mountSegOffset &&
      other.segOffset == segOffset &&
      other.nodeId == nodeId &&
      other.mfeId == mfeId;

  @override
  int get hashCode => Object.hash(mountSegOffset, mfeId, nodeId, segOffset);
}

final class _ChainNode {
  const _ChainNode({
    required this.parent,
    required this.descriptor,
    required this.node,
    required this.mountSegOffset,
    required this.segOffset,
    required this.endSegOffset,
    required this.boundParams,
    required this.segmentRanks,
  });

  final _ChainNode? parent;
  final MfeGraphDescriptor descriptor;
  final MicroNodeSpec node;
  final int mountSegOffset;
  final int segOffset;
  final int endSegOffset;
  final Map<String, Object?>? boundParams;
  final List<int>? segmentRanks;
}

final class _SuffixResult {
  const _SuffixResult(this.ownerNode, this.leaf);
  final _ChainNode ownerNode;
  final _ChainNode leaf;
}

final class _Attempt {
  _Attempt({
    required this.descriptor,
    required this.candidates,
    required this.segOffset,
    required this.mountSegOffset,
    required this.chain,
    this.parentAttempt,
    this.ownerStateKey,
    this.ownerNode,
  });

  final MfeGraphDescriptor descriptor;
  final List<MicroNodeSpec> candidates;
  int next = 0;
  final int segOffset;
  final int mountSegOffset;
  final _ChainNode? chain;
  final _Attempt? parentAttempt;
  final _StateKey? ownerStateKey;
  final _ChainNode? ownerNode;
  bool matched = false;
  bool cyclePruned = false;
  _ChainNode? bestLeaf;
}

final class _MatchSearch {
  _MatchSearch(
    this.index,
    this.segments,
    this.location, {
    this.maxStates,
    required this.mostSpecific,
    required this.rootDescriptors,
  });

  final _Index index;
  final List<String> segments;
  final Uri location;
  final int? maxStates;
  final bool mostSpecific;
  final List<MfeGraphDescriptor> rootDescriptors;

  final List<_Attempt> _stack = [];
  final Set<_StateKey> _failedStates = {};
  final Map<_StateKey, _ChainNode?> _bestPrefix = {};
  final Map<_StateKey, _SuffixResult> _bestSuffix = {};

  int _statesVisited = 0;
  bool budgetExceeded = false;

  _ChainNode? _globalBestLeaf;
  List<int>? _globalBestRanks;

  bool _seedRoots() {
    final limit = maxStates;
    if (limit != null && limit <= 0) {
      budgetExceeded = true;
      return false;
    }
    final built = <_Attempt>[];
    for (final descriptor in rootDescriptors) {
      final roots = index.rootsOf(descriptor);
      if (roots.isEmpty) continue;
      built.add(
        _Attempt(
          descriptor: descriptor,
          candidates: roots,
          segOffset: 0,
          mountSegOffset: 0,
          chain: null,
        ),
      );
    }
    if (built.isEmpty) return false;
    // LIFO: push the last descriptor first so registration order is tried first.
    for (var i = built.length - 1; i >= 0; i--) {
      _stack.add(built[i]);
    }
    return true;
  }

  bool _consumeBudget() {
    final limit = maxStates;
    if (limit != null && _statesVisited >= limit) {
      budgetExceeded = true;
      return false;
    }
    _statesVisited++;
    return true;
  }

  MatchResult? runFirst() {
    if (!_seedRoots()) return null;

    while (_stack.isNotEmpty) {
      final attempt = _stack.last;
      if (attempt.next >= attempt.candidates.length) {
        _popAttempt(attempt);
        continue;
      }
      final node = attempt.candidates[attempt.next++];
      if (!_consumeBudget()) return null;
      final progressed = _step(attempt, node);
      if (progressed != null) return progressed;
    }
    return null;
  }

  MatchedChain? runBest() {
    if (!_seedRoots()) return null;

    while (_stack.isNotEmpty) {
      final attempt = _stack.last;
      if (attempt.next >= attempt.candidates.length) {
        _popAttempt(attempt);
        continue;
      }
      final node = attempt.candidates[attempt.next++];
      if (!_consumeBudget()) return null;
      _step(attempt, node);
    }
    final leaf = _globalBestLeaf;
    return leaf == null ? null : _materialize(leaf);
  }

  void _popAttempt(_Attempt attempt) {
    _stack.removeLast();
    final parent = attempt.parentAttempt;
    if (attempt.cyclePruned) {
      parent?.cyclePruned = true;
    }
    if (attempt.matched) {
      parent?.matched = true;
      if (mostSpecific) {
        final leaf = attempt.bestLeaf;
        if (leaf != null) {
          if (!attempt.cyclePruned &&
              attempt.ownerStateKey != null &&
              attempt.ownerNode != null) {
            _bestSuffix[attempt.ownerStateKey!] = _SuffixResult(
              attempt.ownerNode!,
              leaf,
            );
          }
          if (parent != null) {
            _recordBestOnAttempt(parent, leaf);
          }
        }
      }
    } else if (!attempt.cyclePruned && attempt.ownerStateKey != null) {
      _failedStates.add(attempt.ownerStateKey!);
    }
  }

  MatchResult? _step(_Attempt attempt, MicroNodeSpec node) {
    final segOffset = attempt.segOffset;
    if (_hasZeroProgressCycle(
      attempt.chain,
      attempt.mountSegOffset,
      node.id,
      segOffset,
    )) {
      attempt.cyclePruned = true;
      return null;
    }

    final stateKey = _StateKey(
      attempt.mountSegOffset,
      attempt.descriptor.mfeId,
      node.id,
      segOffset,
    );

    if (_failedStates.contains(stateKey)) return null;

    if (mostSpecific) {
      if (_bestPrefix.containsKey(stateKey)) {
        final prevPrefix = _bestPrefix[stateKey];
        if (_compareChainPrefixes(attempt.chain, prevPrefix) <= 0) {
          return null;
        }
        _bestPrefix[stateKey] = attempt.chain;
        final cached = _bestSuffix[stateKey];
        if (cached != null) {
          final splicedLeaf = _spliceSuffix(attempt.chain, cached);
          attempt.matched = true;
          _recordGlobalBest(splicedLeaf);
          _recordBestOnAttempt(attempt, splicedLeaf);
          return null;
        }
      } else {
        _bestPrefix[stateKey] = attempt.chain;
      }
    }

    if (node is RedirectNodeSpec) {
      if (mostSpecific) {
        // Redirects are terminal for a branch; skip collecting them for mostSpecific.
        return null;
      }
      final taken = _takeAt(node.segments, segOffset);
      if (taken == null) return null;
      final target = index.findNode(attempt.descriptor, node.toNodeId);
      if (target == null) return null;
      final params = _collectParams(attempt.chain, taken.boundParams);
      final targetPath = _render(
        _chainSegments(index, attempt.descriptor, target),
        params,
      );
      if (targetPath == null) return null;
      final leftoverOffset = taken.endSegOffset;
      final path = leftoverOffset >= segments.length
          ? targetPath
          : '$targetPath/${segments.sublist(leftoverOffset).join('/')}';
      return RedirectTo(location.replace(path: path));
    }

    final int endSegOffset;
    final Map<String, Object?>? boundParams;
    final List<int>? segmentRanks;

    if (node is MountNodeSpec) {
      endSegOffset = segOffset;
      boundParams = null;
      segmentRanks = null;
    } else {
      final own = _ownSegments(node);
      final taken = _takeAt(own, segOffset);
      if (taken == null) {
        _failedStates.add(stateKey);
        return null;
      }
      endSegOffset = taken.endSegOffset;
      boundParams = taken.boundParams;
      segmentRanks = mostSpecific && own.isNotEmpty
          ? [for (final s in own) _segmentRank(s)]
          : null;
    }

    final chainNode = _ChainNode(
      parent: attempt.chain,
      descriptor: attempt.descriptor,
      node: node,
      mountSegOffset: attempt.mountSegOffset,
      segOffset: segOffset,
      endSegOffset: endSegOffset,
      boundParams: boundParams,
      segmentRanks: segmentRanks,
    );

    if (node is MountNodeSpec) {
      final target = index.bound(node.addressId);
      if (target == null) {
        _failedStates.add(stateKey);
        return null;
      }
      final roots = index.rootsOf(target);
      if (roots.isEmpty) {
        _failedStates.add(stateKey);
        return null;
      }
      _stack.add(
        _Attempt(
          descriptor: target,
          candidates: roots,
          segOffset: endSegOffset,
          mountSegOffset: endSegOffset,
          chain: chainNode,
          parentAttempt: attempt,
          ownerStateKey: stateKey,
          ownerNode: chainNode,
        ),
      );
      return null;
    }

    if (endSegOffset == segments.length && node is PageNodeSpec) {
      attempt.matched = true;
      if (!mostSpecific) {
        return _materialize(chainNode);
      }
      _bestSuffix[stateKey] = _SuffixResult(chainNode, chainNode);
      _recordGlobalBest(chainNode);
      _recordBestOnAttempt(attempt, chainNode);
      return null;
    }

    final children = index.childrenOf(attempt.descriptor, node.id);
    if (children.isEmpty) {
      _failedStates.add(stateKey);
      return null;
    }
    _stack.add(
      _Attempt(
        descriptor: attempt.descriptor,
        candidates: children,
        segOffset: endSegOffset,
        mountSegOffset: attempt.mountSegOffset,
        chain: chainNode,
        parentAttempt: attempt,
        ownerStateKey: stateKey,
        ownerNode: chainNode,
      ),
    );
    return null;
  }

  bool _hasZeroProgressCycle(
    _ChainNode? chain,
    int mountSegOffset,
    String nodeId,
    int segOffset,
  ) {
    for (
      var cur = chain;
      cur != null && cur.segOffset == segOffset;
      cur = cur.parent
    ) {
      if (cur.node.id == nodeId && cur.mountSegOffset == mountSegOffset) {
        return true;
      }
    }
    return false;
  }

  _TakenAt? _takeAt(List<PathSegment> pattern, int segOffset) {
    final len = pattern.length;
    if (segOffset + len > segments.length) return null;
    Map<String, Object?>? bound;
    for (var i = 0; i < len; i++) {
      final segment = pattern[i];
      final raw = segments[segOffset + i];
      switch (segment) {
        case LiteralSegment(:final value):
          if (raw != value) return null;
        case ParamSegment(:final name, :final type):
          final parsed = _parseParam(type, raw);
          if (parsed == null) return null;
          (bound ??= <String, Object?>{})[name] = parsed;
      }
    }
    return _TakenAt(segOffset + len, bound);
  }

  Map<String, Object?> _collectParams(
    _ChainNode? chain,
    Map<String, Object?>? extra,
  ) {
    final nodes = <_ChainNode>[];
    for (var cur = chain; cur != null; cur = cur.parent) {
      if (cur.boundParams != null) nodes.add(cur);
    }
    final result = <String, Object?>{};
    for (var i = nodes.length - 1; i >= 0; i--) {
      result.addAll(nodes[i].boundParams!);
    }
    if (extra != null) result.addAll(extra);
    return result;
  }

  List<int> _ranksOfChain(_ChainNode? leaf) {
    if (leaf == null) return const [];
    final nodes = <_ChainNode>[];
    for (_ChainNode? cur = leaf; cur != null; cur = cur.parent) {
      if (cur.segmentRanks != null) nodes.add(cur);
    }
    if (nodes.isEmpty) return const [];
    final ranks = <int>[];
    for (var i = nodes.length - 1; i >= 0; i--) {
      ranks.addAll(nodes[i].segmentRanks!);
    }
    return ranks;
  }

  int _compareChainPrefixes(_ChainNode? a, _ChainNode? b) {
    if (identical(a, b)) return 0;
    return _compareRanks(_ranksOfChain(a), _ranksOfChain(b));
  }

  void _recordGlobalBest(_ChainNode leaf) {
    final ranks = _ranksOfChain(leaf);
    if (_globalBestRanks == null || _compareRanks(ranks, _globalBestRanks!) > 0) {
      _globalBestLeaf = leaf;
      _globalBestRanks = ranks;
    }
  }

  void _recordBestOnAttempt(_Attempt attempt, _ChainNode leaf) {
    if (attempt.ownerNode == null) return;
    final prev = attempt.bestLeaf;
    if (prev == null) {
      attempt.bestLeaf = leaf;
      return;
    }
    final candRanks = _ranksOfChain(leaf);
    final prevRanks = _ranksOfChain(prev);
    if (_compareRanks(candRanks, prevRanks) > 0) {
      attempt.bestLeaf = leaf;
    }
  }

  _ChainNode _spliceSuffix(_ChainNode? prefix, _SuffixResult suffix) {
    final reversed = <_ChainNode>[];
    for (_ChainNode? cur = suffix.leaf; cur != null; cur = cur.parent) {
      reversed.add(cur);
      if (identical(cur, suffix.ownerNode)) break;
    }
    _ChainNode? cur = prefix;
    for (var i = reversed.length - 1; i >= 0; i--) {
      final s = reversed[i];
      cur = _ChainNode(
        parent: cur,
        descriptor: s.descriptor,
        node: s.node,
        mountSegOffset: s.mountSegOffset,
        segOffset: s.segOffset,
        endSegOffset: s.endSegOffset,
        boundParams: s.boundParams,
        segmentRanks: s.segmentRanks,
      );
    }
    return cur!;
  }

  MatchedChain _materialize(_ChainNode leaf) {
    final chain = <_ChainNode>[];
    for (_ChainNode? cur = leaf; cur != null; cur = cur.parent) {
      chain.add(cur);
    }

    final visited = <NodeKey>[];
    final frames = <NodeKey>[];
    final resolvedFrames = <MatchedFrame>[];
    final params = <String, Object?>{};
    final caps = <String>{};
    final mountBuf = StringBuffer();
    var cachedMountSegOffset = 0;
    var cachedMountPath = '';
    final locBuf = StringBuffer();
    var locSegOffset = 0;

    for (var i = chain.length - 1; i >= 0; i--) {
      final step = chain[i];
      if (step.mountSegOffset > cachedMountSegOffset) {
        while (cachedMountSegOffset < step.mountSegOffset) {
          mountBuf
            ..write('/')
            ..write(segments[cachedMountSegOffset]);
          cachedMountSegOffset++;
        }
        cachedMountPath = mountBuf.toString();
      }
      final key = NodeKey(cachedMountPath, step.node.id);
      visited.add(key);
      if (step.boundParams != null) {
        params.addAll(step.boundParams!);
      }
      if (step.node.requiredCaps.isNotEmpty) {
        caps.addAll(step.node.requiredCaps);
      }
      if (step.node is PageNodeSpec) {
        frames.add(key);
        while (locSegOffset < step.endSegOffset) {
          locBuf
            ..write('/')
            ..write(segments[locSegOffset]);
          locSegOffset++;
        }
        final concreteLocation = locSegOffset == 0 ? '/' : locBuf.toString();
        resolvedFrames.add(
          MatchedFrame(
            key: key,
            concreteLocation: concreteLocation,
            pathParams: params.isEmpty
                ? const {}
                : Map<String, Object?>.of(params),
            spec: step.node,
            ownerMfeId: step.descriptor.mfeId,
          ),
        );
      }
    }

    return MatchedChain(
      frames: frames,
      resolvedFrames: resolvedFrames,
      visited: visited,
      params: params,
      requiredCaps: caps,
    );
  }
}

final class _TakenAt {
  const _TakenAt(this.endSegOffset, this.boundParams);
  final int endSegOffset;
  final Map<String, Object?>? boundParams;
}

Object? _parseParam(ParamType type, String raw) => switch (type) {
  StringParam() => raw.isEmpty ? null : raw,
  IntegerParam() => _integer.hasMatch(raw) ? int.parse(raw) : null,
  UuidParam() => _uuid.hasMatch(raw) ? raw.toLowerCase() : null,
  RegexParam(:final pattern) =>
    _safeRegex(pattern).hasMatch(raw) ? raw : null,
};

/// Returns a cached compiled RegExp or a never-matching one if the pattern is
/// invalid. Validation of the pattern itself happens in [validate].
RegExp _safeRegex(String pattern) {
  return _regexCache.putIfAbsent(pattern, () {
    try {
      return RegExp(pattern);
    } on FormatException {
      return _neverMatches;
    }
  });
}

List<PathSegment> _chainSegments(
  _Index index,
  MfeGraphDescriptor descriptor,
  MicroNodeSpec node,
) {
  final chain = <MicroNodeSpec>[];
  MicroNodeSpec? current = node;
  final guard = <String>{};
  while (current != null && guard.add(current.id)) {
    chain.add(current);
    final parentId = current.parent;
    current = parentId == null ? null : index.findNode(descriptor, parentId);
  }
  return [for (final item in chain.reversed) ..._ownSegments(item)];
}

// ---------------------------------------------------------------------------
// Static sites (locate / pathFor / param mismatch)
// ---------------------------------------------------------------------------

final class _Site {
  _Site({
    required this.mfeId,
    required this.key,
    required this.pattern,
    required this.paramNames,
    required this.mount,
  });

  final String mfeId;
  final NodeKey key;
  final List<PathSegment> pattern;
  final Set<String> paramNames;
  final MountNodeSpec? mount;
}

List<_Site> _staticSites(
  List<MfeGraphDescriptor> descriptors,
  Map<String, String> bindings,
) {
  final index = _Index(descriptors, bindings);
  final sites = <_Site>[];
  final seen = <String>{};
  final activeStack = <String>{};

  void walk(
    MfeGraphDescriptor descriptor,
    MicroNodeSpec node,
    String mountPath,
    List<PathSegment> pattern,
  ) {
    final cycleKey = '${descriptor.mfeId}|${node.id}';
    if (!activeStack.add(cycleKey)) return;
    try {
      final mark = '${descriptor.mfeId}|$mountPath|${node.id}';
      if (!seen.add(mark)) return;
      final names = <String>{
        for (final segment in pattern)
          if (segment is ParamSegment) segment.name,
      };
      final key = NodeKey(mountPath, node.id);
      sites.add(
        _Site(
          mfeId: descriptor.mfeId,
          key: key,
          pattern: pattern,
          paramNames: names,
          mount: node is MountNodeSpec ? node : null,
        ),
      );
      for (final child in index.childrenOf(descriptor, node.id)) {
        walk(descriptor, child, mountPath, [...pattern, ..._ownSegments(child)]);
      }
      if (node is MountNodeSpec) {
        final target = index.bound(node.addressId);
        if (target == null) return;
        final entered = _joinSymbolic(pattern);
        for (final root in index.rootsOf(target)) {
          walk(target, root, entered, [...pattern, ..._ownSegments(root)]);
        }
      }
    } finally {
      activeStack.remove(cycleKey);
    }
  }

  for (final descriptor in descriptors) {
    for (final root in index.rootsOf(descriptor)) {
      walk(descriptor, root, '', _ownSegments(root));
    }
  }
  return sites;
}

String? _render(List<PathSegment> pattern, Map<String, Object?> params) {
  if (pattern.isEmpty) return '/';
  final parts = <String>[];
  for (final segment in pattern) {
    switch (segment) {
      case LiteralSegment(:final value):
        parts.add(value);
      case ParamSegment(:final name):
        if (!params.containsKey(name)) return null;
        parts.add(Uri.encodeComponent('${params[name]}'));
    }
  }
  return '/${parts.join('/')}';
}

String _joinSymbolic(List<PathSegment> pattern) {
  if (pattern.isEmpty) return '';
  final parts = <String>[];
  for (final segment in pattern) {
    switch (segment) {
      case LiteralSegment(:final value):
        parts.add(value);
      case ParamSegment(:final name):
        parts.add(':$name');
    }
  }
  return '/${parts.join('/')}';
}

// ---------------------------------------------------------------------------
// Validation helpers
// ---------------------------------------------------------------------------

List<ShadowedNode> _shadows(MfeGraphDescriptor descriptor) {
  final warnings = <ShadowedNode>[];
  final groups = <String, List<MicroNodeSpec>>{};
  for (final node in descriptor.nodes) {
    groups.putIfAbsent(node.parent ?? '', () => []).add(node);
  }
  for (final siblings in groups.values) {
    for (var i = 0; i < siblings.length; i++) {
      final later = siblings[i];
      if (later is MountNodeSpec) continue;
      for (var j = 0; j < i; j++) {
        final earlier = siblings[j];
        if (earlier is MountNodeSpec) continue;
        if (_covers(_ownSegments(earlier), _ownSegments(later))) {
          warnings.add(ShadowedNode(later.id));
          break;
        }
      }
    }
  }
  return warnings;
}

bool _covers(List<PathSegment> earlier, List<PathSegment> later) {
  if (earlier.length != later.length) return false;
  for (var i = 0; i < earlier.length; i++) {
    if (!_segmentCovers(earlier[i], later[i])) return false;
  }
  return true;
}

bool _segmentCovers(PathSegment earlier, PathSegment later) {
  if (earlier is ParamSegment && earlier.type == ParamType.string) return true;
  if (earlier is LiteralSegment && later is LiteralSegment) {
    return earlier.value == later.value;
  }
  if (earlier is ParamSegment && later is ParamSegment) {
    return earlier.type == later.type;
  }
  if (earlier is ParamSegment && later is LiteralSegment) {
    return _parseParam(earlier.type, later.value) != null;
  }
  return false;
}

List<RedirectCycle> _redirectCycles(Map<String, RedirectNodeSpec> redirects) {
  final errors = <RedirectCycle>[];
  final color = <String, int>{};
  void dfs(String id, List<String> stack) {
    color[id] = 1;
    stack.add(id);
    final next = redirects[id]?.toNodeId;
    if (next != null && redirects.containsKey(next)) {
      final mark = color[next] ?? 0;
      if (mark == 1) {
        final start = stack.indexOf(next);
        errors.add(RedirectCycle(stack.sublist(start)));
      } else if (mark == 0) {
        dfs(next, stack);
      }
    }
    stack.removeLast();
    color[id] = 2;
  }

  for (final id in redirects.keys) {
    if ((color[id] ?? 0) == 0) dfs(id, []);
  }
  return errors;
}

List<NonConsumingCycle> _nonConsumingCycles(
  List<MfeGraphDescriptor> descriptors,
  Map<String, String> bindings,
) {
  final index = _Index(descriptors, bindings);
  final zero = <String, MicroNodeSpec>{};
  String token(MfeGraphDescriptor descriptor, MicroNodeSpec node) =>
      '${descriptor.mfeId}/${node.id}';

  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      final isZero =
          node is MountNodeSpec ||
          (node is GroupNodeSpec && node.segments.isEmpty);
      if (isZero) zero[token(descriptor, node)] = node;
    }
  }

  final edges = <String, List<String>>{};
  void link(String from, String to) =>
      edges.putIfAbsent(from, () => []).add(to);

  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      final from = token(descriptor, node);
      if (!zero.containsKey(from)) continue;
      for (final child in index.childrenOf(descriptor, node.id)) {
        final to = token(descriptor, child);
        if (zero.containsKey(to)) link(from, to);
      }
      if (node is MountNodeSpec) {
        final target = index.bound(node.addressId);
        if (target == null) continue;
        for (final root in index.rootsOf(target)) {
          final to = token(target, root);
          if (zero.containsKey(to)) link(from, to);
        }
      }
    }
  }

  final errors = <NonConsumingCycle>[];
  final color = <String, int>{};
  void dfs(String id, List<String> stack) {
    color[id] = 1;
    stack.add(id);
    for (final next in edges[id] ?? const <String>[]) {
      final mark = color[next] ?? 0;
      if (mark == 1) {
        final start = stack.indexOf(next);
        errors.add(NonConsumingCycle(stack.sublist(start)));
      } else if (mark == 0) {
        dfs(next, stack);
      }
    }
    stack.removeLast();
    color[id] = 2;
  }

  for (final id in zero.keys) {
    if ((color[id] ?? 0) == 0) dfs(id, []);
  }
  return errors;
}
