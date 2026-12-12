// ignore_for_file: avoid_print

import 'package:mfe_annotations/mfe_annotations.dart';

/// Pure-Dart profiler/benchmark for the M17/M18 navigation graph matcher
/// (`match`, `locate`, `validate`) in `package:mfe_annotations`.
///
/// Run from workspace root:
///   dart run packages/mfe_annotations/tool/benchmark_graph_matcher.dart
void main() {
  stdoutBanner();

  _benchmarkTypicalFederatedGraph();
  _benchmarkDeepConsumingCycle();
  _benchmarkDiamondDag();
}

void stdoutBanner() {
  print('===================================================================');
  print('mfe_annotations Graph Matcher Benchmark (M19.4)');
  print('===================================================================');
  print('');
}

// ---------------------------------------------------------------------------
// Harness helpers
// ---------------------------------------------------------------------------

final class _BenchStats {
  const _BenchStats({
    required this.iterations,
    required this.p50Us,
    required this.p95Us,
  });

  final int iterations;
  final double p50Us;
  final double p95Us;

  String format() =>
      'p50=${_fmtUs(p50Us)} (${_fmtMs(p50Us)}), '
      'p95=${_fmtUs(p95Us)} (${_fmtMs(p95Us)}) '
      '[n=$iterations]';
}

String _fmtUs(double us) => '${us.toStringAsFixed(1)} us';
String _fmtMs(double us) => '${(us / 1000.0).toStringAsFixed(3)} ms';

Object? _sink;

_BenchStats _measure(
  Object? Function() fn, {
  int warmup = 20,
  int iterations = 200,
}) {
  for (var i = 0; i < warmup; i++) {
    _sink = fn();
  }

  final samplesUs = <int>[];
  final sw = Stopwatch();
  for (var i = 0; i < iterations; i++) {
    sw
      ..reset()
      ..start();
    _sink = fn();
    sw.stop();
    samplesUs.add(sw.elapsedMicroseconds);
  }
  // Keep _sink alive so the VM cannot dead-code-eliminate calls.
  if (_sink == Object()) {
    print('');
  }

  samplesUs.sort();
  return _BenchStats(
    iterations: iterations,
    p50Us: _percentile(samplesUs, 0.50),
    p95Us: _percentile(samplesUs, 0.95),
  );
}

double _percentile(List<int> sorted, double p) {
  if (sorted.isEmpty) return 0;
  final idx = ((sorted.length - 1) * p).round();
  return sorted[idx].toDouble();
}

// ---------------------------------------------------------------------------
// Benchmark A: Typical federated graph (host + 10 MFEs, ~50 nodes)
// ---------------------------------------------------------------------------

void _benchmarkTypicalFederatedGraph() {
  print('--- (a) Typical Federated Graph: host + 10 MFEs ---');

  final descriptors = <MfeGraphDescriptor>[];
  final addressBindings = <String, String>{};
  final hostNodes = <MicroNodeSpec>[
    const ShellNodeSpec(id: 'host.shell'),
    const PageNodeSpec(
      id: 'host.home',
      parent: 'host.shell',
      segments: [LiteralSegment('home')],
    ),
    const RedirectNodeSpec(
      id: 'host.legacy',
      segments: [LiteralSegment('index')],
      toNodeId: 'host.home',
    ),
  ];

  // 5 top-level MFEs mounted directly on host.shell (each 4 nodes = 20),
  // plus 5 nested sub-MFEs mounted from the first 5 MFEs (each 4 nodes = 20).
  // Total = 3 + 5 (host) + 5*4 + 5*4 = 48? Let's add 2 more host nodes = 50.
  hostNodes.addAll(const [
    PageNodeSpec(
      id: 'host.settings',
      parent: 'host.shell',
      segments: [LiteralSegment('settings')],
      requiredCaps: {'auth.user'},
    ),
    PageNodeSpec(
      id: 'host.not_found',
      segments: [LiteralSegment('404')],
    ),
  ]);

  for (var i = 1; i <= 5; i++) {
    final addr = 'mfe_$i.root';
    hostNodes.add(
      MountNodeSpec(
        id: 'host.mount_$i',
        parent: 'host.shell',
        addressId: addr,
      ),
    );
    addressBindings[addr] = 'mfe_$i';
  }

  descriptors.add(
    MfeGraphDescriptor(
      mfeId: 'host',
      moduleUri: 'package:host_shell/host_module.dart',
      nodes: hostNodes,
    ),
  );

  for (var i = 1; i <= 5; i++) {
    final prefix = 'area$i';
    final subIndex = i + 5;
    final subAddr = 'mfe_$subIndex.root';
    addressBindings[subAddr] = 'mfe_$subIndex';

    descriptors.add(
      MfeGraphDescriptor(
        mfeId: 'mfe_$i',
        moduleUri: 'package:mfe_$i/module.dart',
        nodes: [
          GroupNodeSpec(
            id: 'mfe_$i.group',
            segments: [LiteralSegment(prefix)],
            requiredCaps: {'cap_$i'},
          ),
          PageNodeSpec(
            id: 'mfe_$i.list',
            parent: 'mfe_$i.group',
            segments: const [],
          ),
          PageNodeSpec(
            id: 'mfe_$i.detail',
            parent: 'mfe_$i.group',
            segments: const [
              LiteralSegment('item'),
              ParamSegment('itemId', type: ParamType.integer),
            ],
          ),
          MountNodeSpec(
            id: 'mfe_$i.mount_sub',
            parent: 'mfe_$i.group',
            addressId: subAddr,
          ),
        ],
      ),
    );

    descriptors.add(
      MfeGraphDescriptor(
        mfeId: 'mfe_$subIndex',
        moduleUri: 'package:mfe_$subIndex/module.dart',
        nodes: [
          GroupNodeSpec(
            id: 'mfe_$subIndex.group',
            segments: [LiteralSegment('sub$subIndex')],
          ),
          PageNodeSpec(
            id: 'mfe_$subIndex.overview',
            parent: 'mfe_$subIndex.group',
            segments: const [],
          ),
          PageNodeSpec(
            id: 'mfe_$subIndex.edit',
            parent: 'mfe_$subIndex.group',
            segments: const [
              ParamSegment('id', type: ParamType.string),
              LiteralSegment('edit'),
            ],
            requiredCaps: {'cap_$subIndex.write'},
          ),
          PageNodeSpec(
            id: 'mfe_$subIndex.audit',
            parent: 'mfe_$subIndex.group',
            segments: const [LiteralSegment('audit')],
          ),
        ],
      ),
    );
  }

  final totalNodes = descriptors.fold<int>(0, (s, d) => s + d.nodes.length);
  final validation = validate(descriptors, addressBindings: addressBindings);
  print(
    'Descriptors: ${descriptors.length} (host + 10 MFEs), '
    'Nodes: $totalNodes, '
    'validate().isClean=${validation.isClean} '
    '(errors=${validation.errors.length}, warnings=${validation.warnings.length})',
  );

  final shallowUri = Uri.parse('/home');
  final deepUri = Uri.parse('/area5/sub10/abc-123/edit');
  final missUri = Uri.parse('/area5/sub10/unknown/route/miss');

  final s1 = _measure(
    () => match(descriptors, shallowUri, addressBindings: addressBindings),
  );
  final s2 = _measure(
    () => match(descriptors, deepUri, addressBindings: addressBindings),
  );
  final s3 = _measure(
    () => match(descriptors, missUri, addressBindings: addressBindings),
  );
  final s4 = _measure(
    () => match(
      descriptors,
      deepUri,
      addressBindings: addressBindings,
      mostSpecific: true,
    ),
  );
  final s5 = _measure(
    () => locate(descriptors, 'mfe_10.root', addressBindings: addressBindings),
  );
  final s6 = _measure(
    () => validate(descriptors, addressBindings: addressBindings),
    warmup: 10,
    iterations: 100,
  );

  print('  match(shallow, mostSpecific: false): ${s1.format()}');
  print('  match(deep,    mostSpecific: false): ${s2.format()}');
  print('  match(miss,    mostSpecific: false): ${s3.format()}');
  print('  match(deep,    mostSpecific: true ): ${s4.format()}');
  print('  locate(mfe_10.root):                 ${s5.format()}');
  print('  validate():                          ${s6.format()}');
  print('');
}

// ---------------------------------------------------------------------------
// Benchmark B: Deep consuming-cycle recursion (10, 50, 200, 500 segments)
// ---------------------------------------------------------------------------

void _benchmarkDeepConsumingCycle() {
  print('--- (b) Deep Consuming-Cycle Recursion (Self-Referential Tree) ---');

  const descriptors = <MfeGraphDescriptor>[
    MfeGraphDescriptor(
      mfeId: 'categories',
      moduleUri: 'package:categories_mfe/module.dart',
      nodes: [
        PageNodeSpec(
          id: 'cat.node',
          segments: [ParamSegment('slug', type: ParamType.string)],
        ),
        MountNodeSpec(
          id: 'cat.recurse',
          parent: 'cat.node',
          addressId: 'categories.self',
        ),
      ],
    ),
  ];
  const bindings = <String, String>{'categories.self': 'categories'};
  // Note: validate() is skipped here because _staticSites() recursively
  // expands symbolic mountPath on consuming cycles until stack overflow.

  for (final depth in const [10, 50, 200, 500]) {
    final uri = Uri.parse(
      '/${List.generate(depth, (i) => 'c$i').join('/')}',
    );
    final iters = depth >= 200 ? 40 : 120;
    final warmup = depth >= 200 ? 5 : 15;

    final firstMatch = match(descriptors, uri, addressBindings: bindings);
    final frameCount = firstMatch is MatchedChain ? firstMatch.frames.length : -1;

    final firstStats = _measure(
      () => match(descriptors, uri, addressBindings: bindings),
      warmup: warmup,
      iterations: iters,
    );
    final specificStats = _measure(
      () => match(
        descriptors,
        uri,
        addressBindings: bindings,
        mostSpecific: true,
      ),
      warmup: warmup,
      iterations: iters,
    );

    print('  depth=$depth (frames=$frameCount):');
    print('    mostSpecific: false -> ${firstStats.format()}');
    print('    mostSpecific: true  -> ${specificStats.format()}');
  }
  print('');
}

// ---------------------------------------------------------------------------
// Benchmark C: Pathological branching diamond DAG (8, 10, 12 layers)
// ---------------------------------------------------------------------------

void _benchmarkDiamondDag() {
  print('--- (c) Pathological Branching Diamond DAG ---');

  for (final layers in const [8, 10, 12]) {
    final descriptors = <MfeGraphDescriptor>[];
    final bindings = <String, String>{};

    for (var i = 0; i < layers; i++) {
      final nextAddr = 'dag.layer_${i + 1}';
      bindings[nextAddr] = 'layer_${i + 1}';
      descriptors.add(
        MfeGraphDescriptor(
          mfeId: 'layer_$i',
          moduleUri: 'package:dag/layer_$i.dart',
          nodes: [
            GroupNodeSpec(
              id: 'l${i}_literal',
              segments: const [LiteralSegment('s')],
            ),
            MountNodeSpec(
              id: 'l${i}_mount_a',
              parent: 'l${i}_literal',
              addressId: nextAddr,
            ),
            GroupNodeSpec(
              id: 'l${i}_param',
              segments: [ParamSegment('p$i')],
            ),
            MountNodeSpec(
              id: 'l${i}_mount_b',
              parent: 'l${i}_param',
              addressId: nextAddr,
            ),
          ],
        ),
      );
    }

    descriptors.add(
      MfeGraphDescriptor(
        mfeId: 'layer_$layers',
        moduleUri: 'package:dag/layer_$layers.dart',
        nodes: const [
          PageNodeSpec(id: 'sink', segments: [LiteralSegment('end')]),
        ],
      ),
    );

    final uri = Uri.parse('/${List.filled(layers, 's').join('/')}/end');

    final firstStats = _measure(
      () => match(descriptors, uri, addressBindings: bindings),
      warmup: 15,
      iterations: 150,
    );

    // mostSpecific: true explores 2^layers converging paths via runAll().
    final specWarmup = layers >= 12 ? 2 : 5;
    final specIters = layers >= 12 ? 15 : 40;
    final specificStats = _measure(
      () => match(
        descriptors,
        uri,
        addressBindings: bindings,
        mostSpecific: true,
      ),
      warmup: specWarmup,
      iterations: specIters,
    );

    final ratio = specificStats.p50Us / (firstStats.p50Us > 0 ? firstStats.p50Us : 1);
    print('  layers=$layers (2^$layers = ${1 << layers} converging paths):');
    print('    mostSpecific: false -> ${firstStats.format()}');
    print('    mostSpecific: true  -> ${specificStats.format()}');
    print('    slowdown ratio (p50 true / p50 false): ${ratio.toStringAsFixed(1)}x');
  }
  print('');
}
