/// Iterative matcher, locate(), and validate() for the navigation graph.
///
/// Matching is synchronous and terminating: a state is (mount instance,
/// node, remaining segment count). A repeated state has made no progress
/// and is abandoned, so a zero-consumption cycle cannot loop forever.
library;

import 'graph.dart';

final _integer = RegExp(r'^-?\d+$');
final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Synchronous pure match. [addressBindings] maps a mount `addressId` to the
/// bound descriptor's `mfeId`.
///
/// When [mostSpecific] is true, every successful match is collected and the
/// one that consumed the most path segments is returned (ties broken by
/// preferring more literal segments). Default is first-match (unchanged).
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
}) {
  if (maxStates != null && maxStates <= 0) {
    return MatchBudgetExceeded(maxStates);
  }
  final index = _Index(descriptors, addressBindings);
  final segments = _segmentsOf(location);
  final search = _MatchSearch(index, segments, location, maxStates: maxStates);
  if (!mostSpecific) {
    final found = search.run();
    if (search.budgetExceeded) return MatchBudgetExceeded(maxStates!);
    return found ?? const NoMatch();
  }
  final all = search.runAll();
  if (search.budgetExceeded) return MatchBudgetExceeded(maxStates!);
  if (all.isEmpty) return const NoMatch();
  all.sort((a, b) {
    final aSeg = a.visited.length; // proxy for specificity
    final bSeg = b.visited.length;
    if (aSeg != bSeg) return bSeg.compareTo(aSeg); // longer first
    return 0;
  });
  return all.first;
}

/// Canonical mount, else the single param-satisfiable mount, else throws
/// [AmbiguousLocate]. A canonical mount that cannot bind [params] throws
/// [ParamMismatch]. An unknown address throws [DanglingAddress].
///
/// When [via] is supplied, only mounts whose [NodeKey] equals [via] or whose
/// mount path is under [via.mountPath] are considered. If none remain, throws
/// [DanglingAddress].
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
      final known = target != null && descriptors.any((d) => d.mfeId == target);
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

class _Index {
  _Index(this.descriptors, this.bindings);

  final List<MfeGraphDescriptor> descriptors;
  final Map<String, String> bindings;

  List<MicroNodeSpec> rootsOf(MfeGraphDescriptor descriptor) =>
      descriptor.nodes.where((node) => node.parent == null).toList();

  List<MicroNodeSpec> childrenOf(MfeGraphDescriptor descriptor, String id) =>
      descriptor.nodes.where((node) => node.parent == id).toList();

  MfeGraphDescriptor? lookup(String mfeId) {
    for (final descriptor in descriptors) {
      if (descriptor.mfeId == mfeId) return descriptor;
    }
    return null;
  }

  MfeGraphDescriptor? bound(String addressId) {
    final mfeId = bindings[addressId];
    if (mfeId == null) return null;
    return lookup(mfeId);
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

// ---------------------------------------------------------------------------
// Match
// ---------------------------------------------------------------------------

class _Attempt {
  _Attempt({
    required this.descriptor,
    required this.candidates,
    required this.remaining,
    required this.mountPath,
    required this.consumed,
    required this.params,
    required this.caps,
    required this.frames,
    required this.visited,
    required this.seen,
  });

  final MfeGraphDescriptor descriptor;
  final List<MicroNodeSpec> candidates;
  int next = 0;
  final List<String> remaining;
  final String mountPath;
  final List<String> consumed;
  final Map<String, Object?> params;
  final Set<String> caps;
  final List<NodeKey> frames;
  final List<NodeKey> visited;
  final Set<String> seen;
}

class _MatchSearch {
  _MatchSearch(this.index, this.segments, this.location, {this.maxStates});

  final _Index index;
  final List<String> segments;
  final Uri location;
  final int? maxStates;
  final List<_Attempt> _stack = [];
  int _statesVisited = 0;
  bool budgetExceeded = false;

  bool _seedRoots() {
    final limit = maxStates;
    if (limit != null && limit <= 0) {
      budgetExceeded = true;
      return false;
    }
    final roots = <_Rooted>[];
    for (final descriptor in index.descriptors) {
      for (final node in index.rootsOf(descriptor)) {
        roots.add(_Rooted(descriptor, node));
      }
    }
    if (roots.isEmpty) return false;
    _pushRoots(
      roots,
      segments,
      '',
      const [],
      const {},
      const {},
      const [],
      const [],
      const {},
    );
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

  MatchResult? run() {
    if (!_seedRoots()) return null;

    while (_stack.isNotEmpty) {
      final attempt = _stack.last;
      if (attempt.next >= attempt.candidates.length) {
        _stack.removeLast();
        continue;
      }
      final node = attempt.candidates[attempt.next++];
      if (!_consumeBudget()) return null;
      final progressed = _step(attempt, node);
      if (progressed is RedirectTo) return progressed;
      if (progressed is MatchedChain) return progressed;
    }
    return null;
  }

  /// Collect every successful MatchedChain (used by mostSpecific).
  List<MatchedChain> runAll() {
    if (!_seedRoots()) return const [];

    final found = <MatchedChain>[];
    while (_stack.isNotEmpty) {
      final attempt = _stack.last;
      if (attempt.next >= attempt.candidates.length) {
        _stack.removeLast();
        continue;
      }
      final node = attempt.candidates[attempt.next++];
      if (!_consumeBudget()) return found;
      final progressed = _step(attempt, node);
      if (progressed is MatchedChain) found.add(progressed);
      // Redirects are terminal for a branch; skip collecting them for mostSpecific
    }
    return found;
  }

  void _pushRoots(
    List<_Rooted> roots,
    List<String> remaining,
    String mountPath,
    List<String> consumed,
    Map<String, Object?> params,
    Set<String> caps,
    List<NodeKey> frames,
    List<NodeKey> visited,
    Set<String> seen,
  ) {
    if (roots.isEmpty) return;
    final built = <_Attempt>[];
    var start = 0;
    while (start < roots.length) {
      final descriptor = roots[start].descriptor;
      final candidates = <MicroNodeSpec>[];
      while (start < roots.length &&
          identical(roots[start].descriptor, descriptor)) {
        candidates.add(roots[start].node);
        start++;
      }
      built.add(
        _Attempt(
          descriptor: descriptor,
          candidates: candidates,
          remaining: remaining,
          mountPath: mountPath,
          consumed: consumed,
          params: params,
          caps: caps,
          frames: frames,
          visited: visited,
          seen: seen,
        ),
      );
    }
    // LIFO: push the last group first so registration order is tried first.
    for (final attempt in built.reversed) {
      _stack.add(attempt);
    }
  }

  MatchResult? _step(_Attempt attempt, MicroNodeSpec node) {
    final state = '${attempt.mountPath}|${node.id}|${attempt.remaining.length}';
    if (attempt.seen.contains(state)) return null;

    if (node is RedirectNodeSpec) {
      final taken = _take(node.segments, attempt.remaining, attempt.params);
      if (taken == null) return null;
      final target = _find(attempt.descriptor, node.toNodeId);
      if (target == null) return null;
      final targetPath = _render(
        _chainSegments(attempt.descriptor, target),
        taken.params,
      );
      if (targetPath == null) return null;
      final leftover = taken.remaining;
      final path = leftover.isEmpty
          ? targetPath
          : '$targetPath/${leftover.join('/')}';
      return RedirectTo(location.replace(path: path));
    }

    final taken = node is MountNodeSpec
        ? _Taken(attempt.remaining, attempt.params, const [])
        : _take(_ownSegments(node), attempt.remaining, attempt.params);
    if (taken == null) return null;

    final consumed = [...attempt.consumed, ...taken.added];
    final caps = {...attempt.caps, ...node.requiredCaps};
    final seen = {...attempt.seen, state};
    final key = NodeKey(attempt.mountPath, node.id);
    final visited = [...attempt.visited, key];

    if (node is MountNodeSpec) {
      final target = index.bound(node.addressId);
      if (target == null) return null;
      final mountPath = _join(consumed);
      final roots = index.rootsOf(target);
      if (roots.isEmpty) return null;
      _pushRoots(
        [for (final root in roots) _Rooted(target, root)],
        taken.remaining,
        mountPath,
        consumed,
        taken.params,
        caps,
        attempt.frames,
        visited,
        seen,
      );
      return null;
    }

    if (taken.remaining.isEmpty && node is PageNodeSpec) {
      return MatchedChain(
        frames: [...attempt.frames, key],
        visited: visited,
        params: taken.params,
        requiredCaps: caps,
      );
    }

    final children = index.childrenOf(attempt.descriptor, node.id);
    if (children.isEmpty) return null;
    _stack.add(
      _Attempt(
        descriptor: attempt.descriptor,
        candidates: children,
        remaining: taken.remaining,
        mountPath: attempt.mountPath,
        consumed: consumed,
        params: taken.params,
        caps: caps,
        frames: node is PageNodeSpec
            ? [...attempt.frames, key]
            : attempt.frames,
        visited: visited,
        seen: seen,
      ),
    );
    return null;
  }
}

class _Rooted {
  const _Rooted(this.descriptor, this.node);
  final MfeGraphDescriptor descriptor;
  final MicroNodeSpec node;
}

class _Taken {
  const _Taken(this.remaining, this.params, this.added);
  final List<String> remaining;
  final Map<String, Object?> params;
  final List<String> added;
}

_Taken? _take(
  List<PathSegment> pattern,
  List<String> remaining,
  Map<String, Object?> params,
) {
  if (pattern.length > remaining.length) return null;
  final next = Map<String, Object?>.of(params);
  for (var i = 0; i < pattern.length; i++) {
    final segment = pattern[i];
    final raw = remaining[i];
    switch (segment) {
      case LiteralSegment(:final value):
        if (raw != value) return null;
      case ParamSegment(:final name, :final type):
        final parsed = _parseParam(type, raw);
        if (parsed == null) return null;
        next[name] = parsed;
    }
  }
  return _Taken(
    remaining.sublist(pattern.length),
    next,
    remaining.sublist(0, pattern.length),
  );
}

Object? _parseParam(ParamType type, String raw) => switch (type) {
  StringParam() => raw.isEmpty ? null : raw,
  IntegerParam() => _integer.hasMatch(raw) ? int.parse(raw) : null,
  UuidParam() => _uuid.hasMatch(raw) ? raw.toLowerCase() : null,
  RegexParam(:final pattern) =>
    _safeRegex(pattern).hasMatch(raw) ? raw : null,
};

/// Returns a compiled RegExp or a never-matching one if the pattern is invalid.
/// Validation of the pattern itself happens in [validate].
RegExp _safeRegex(String pattern) {
  try {
    return RegExp(pattern);
  } on FormatException {
    return RegExp(r'(?!x)x'); // never matches
  }
}

String _join(List<String> consumed) =>
    consumed.isEmpty ? '' : '/${consumed.join('/')}';

MicroNodeSpec? _find(MfeGraphDescriptor descriptor, String id) {
  for (final node in descriptor.nodes) {
    if (node.id == id) return node;
  }
  return null;
}

List<PathSegment> _chainSegments(
  MfeGraphDescriptor descriptor,
  MicroNodeSpec node,
) {
  final chain = <MicroNodeSpec>[];
  MicroNodeSpec? current = node;
  final guard = <String>{};
  while (current != null && guard.add(current.id)) {
    chain.add(current);
    final parentId = current.parent;
    current = parentId == null ? null : _find(descriptor, parentId);
  }
  return [for (final item in chain.reversed) ..._ownSegments(item)];
}

// ---------------------------------------------------------------------------
// Static sites (locate / pathFor / param mismatch)
// ---------------------------------------------------------------------------

class _Site {
  _Site({
    required this.key,
    required this.pattern,
    required this.paramNames,
    required this.mount,
  });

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

  void walk(
    MfeGraphDescriptor descriptor,
    MicroNodeSpec node,
    String mountPath,
    List<PathSegment> pattern,
  ) {
    final mark = '${descriptor.mfeId}|$mountPath|${node.id}';
    if (!seen.add(mark)) return;
    final names = <String>{
      for (final segment in pattern)
        if (segment is ParamSegment) segment.name,
    };
    final key = NodeKey(mountPath, node.id);
    sites.add(
      _Site(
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

