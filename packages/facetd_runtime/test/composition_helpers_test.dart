import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:test/test.dart';

FacetdGraphDescriptor _descriptor(String id, List<MicroNodeSpec> nodes) {
  return FacetdGraphDescriptor(
    mfeId: id,
    moduleUri: 'package:$id/$id.dart',
    nodes: nodes,
  );
}

void main() {
  group('findNodeSpecById', () {
    test('searches descriptors linearly in order and returns first match', () {
      const hostNode = PageNodeSpec(
        id: 'shared',
        segments: [LiteralSegment('a')],
      );
      const moduleNode = PageNodeSpec(
        id: 'shared',
        segments: [LiteralSegment('b')],
      );
      const moduleOnly = PageNodeSpec(
        id: 'child.page',
        segments: [LiteralSegment('c')],
      );
      final descriptors = [
        _descriptor('host', const [hostNode]),
        _descriptor('child', const [moduleNode, moduleOnly]),
      ];

      expect(findNodeSpecById(descriptors, 'shared'), same(hostNode));
      expect(findNodeSpecById(descriptors, 'child.page'), same(moduleOnly));
      expect(findNodeSpecById(descriptors, 'missing'), isNull);
      expect(findNodeSpecById(const [], 'shared'), isNull);
    });
  });

  group('findNodeSpecByKey', () {
    const hostShared = ShellNodeSpec(id: 'shared');
    const moduleShared = PageNodeSpec(
      id: 'shared',
      segments: [LiteralSegment('m')],
    );
    const hostOnly = ShellNodeSpec(id: 'host.shell');
    const moduleOnly = PageNodeSpec(
      id: 'child.page',
      segments: [LiteralSegment('c')],
    );
    final descriptors = [
      _descriptor('host', const [hostShared, hostOnly]),
      _descriptor('child', const [moduleShared, moduleOnly]),
    ];

    test('returns null when descriptors is empty', () {
      expect(findNodeSpecByKey(const [], const NodeKey('', 'shared')), isNull);
    });

    test('prefers descriptors.first when mountPath is empty', () {
      expect(
        findNodeSpecByKey(descriptors, const NodeKey('', 'shared')),
        same(hostShared),
      );
    });

    test('prefers descriptors.skip(1) when mountPath is non-empty', () {
      expect(
        findNodeSpecByKey(descriptors, const NodeKey('/sub', 'shared')),
        same(moduleShared),
      );
    });

    test('falls back to all descriptors when not found in preferred slice', () {
      expect(
        findNodeSpecByKey(descriptors, const NodeKey('', 'child.page')),
        same(moduleOnly),
      );
      expect(
        findNodeSpecByKey(descriptors, const NodeKey('/sub', 'host.shell')),
        same(hostOnly),
      );
      expect(
        findNodeSpecByKey(descriptors, const NodeKey('/sub', 'missing')),
        isNull,
      );
    });
  });

  group('evaluateCompositionAcl', () {
    const mountKey = NodeKey('', 'host.mount');
    const chain = MatchedChain(
      frames: [NodeKey('/sub', 'child.page')],
      visited: [
        NodeKey('', 'host.root'),
        mountKey,
        NodeKey('/sub', 'child.page'),
      ],
      requiredCaps: {'read', 'write'},
    );

    test('merges CapabilityGrants from rootScope and grantSource', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(id: 'host.root', segments: [LiteralSegment('root')]),
          MountNodeSpec(id: 'host.mount', addressId: 'child.page'),
        ]),
        _descriptor('child', const [
          PageNodeSpec(id: 'child.page', segments: [LiteralSegment('page')]),
        ]),
      ];

      final bus = MicroContractBus();
      addTearDown(bus.dispose);
      final scopeWithRead = DefaultMicroScope(bus: bus)
        ..registerSingleton<CapabilityGrants>(const CapabilityGrants({'read'}));
      final controller = RuntimeCapabilityGrantController(
        const CapabilityGrants({'write'}),
      );
      addTearDown(controller.dispose);

      // Merged caps from scope + controller satisfy requiredCaps.
      final granted = evaluateCompositionAcl(
        chain: chain,
        descriptors: descriptors,
        rootScope: scopeWithRead,
        grantSource: controller,
      );
      expect(granted, isA<Granted>());

      // Scope-only grants work when grantSource is null.
      final scopeOnlyDenied = evaluateCompositionAcl(
        chain: chain,
        descriptors: descriptors,
        rootScope: scopeWithRead,
      );
      expect(scopeOnlyDenied, isA<Denied>());
      expect((scopeOnlyDenied as Denied).missing, {'write'});

      // Controller-only grants work when rootScope has no CapabilityGrants.
      final emptyScope = DefaultMicroScope(bus: bus);
      final controllerWithRoot = evaluateCompositionAcl(
        chain: chain,
        descriptors: descriptors,
        rootScope: emptyScope,
        grantSource: controller,
        rootGrants: const {'read'},
      );
      expect(controllerWithRoot, isA<Granted>());

      // Denied caps from either source are merged and override grants.
      controller.deny('write');
      final mergedDenied = evaluateCompositionAcl(
        chain: chain,
        descriptors: descriptors,
        rootScope: scopeWithRead,
        grantSource: controller,
      );
      expect(mergedDenied, isA<Denied>());
      final d = mergedDenied as Denied;
      expect(d.missing, {'write'});
      expect(d.explicitlyDenied, {'write'});
    });

    test('collects MountNodeSpec maskCaps and deniedCaps without mutating input maps', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(id: 'host.root', segments: [LiteralSegment('root')]),
          MountNodeSpec(
            id: 'host.mount',
            addressId: 'child.page',
            maskCaps: {'write'},
            deniedCaps: {'banned'},
          ),
        ]),
        _descriptor('child', const [
          PageNodeSpec(id: 'child.page', segments: [LiteralSegment('page')]),
        ]),
      ];
      final bus = MicroContractBus();
      addTearDown(bus.dispose);
      final rootScope = DefaultMicroScope(bus: bus);
      final initialMasks = <NodeKey, Set<String>>{
        mountKey: {'extraMask'},
      };
      final initialDenies = <NodeKey, Set<String>>{
        mountKey: {'extraDeny'},
      };

      final maskedDecision = evaluateCompositionAcl(
        chain: chain,
        descriptors: descriptors,
        rootScope: rootScope,
        rootGrants: const {'read', 'write', 'banned'},
        mountMaskCaps: initialMasks,
        mountDeniedCaps: initialDenies,
      );
      expect(maskedDecision, isA<Denied>());
      final d = maskedDecision as Denied;
      expect(d.missing, {'write'});
      expect(d.explicitlyDenied, {'banned'});

      // Original maps must remain untouched (copy-on-write).
      expect(initialMasks[mountKey], {'extraMask'});
      expect(initialDenies[mountKey], {'extraDeny'});
    });

    test('merges mountGrants with rootGrants for visited mounts', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(id: 'host.root', segments: [LiteralSegment('root')]),
          MountNodeSpec(id: 'host.mount', addressId: 'child.page'),
        ]),
        _descriptor('child', const [
          PageNodeSpec(id: 'child.page', segments: [LiteralSegment('page')]),
        ]),
      ];
      final bus = MicroContractBus();
      addTearDown(bus.dispose);
      final rootScope = DefaultMicroScope(bus: bus);

      final decision = evaluateCompositionAcl(
        chain: chain,
        descriptors: descriptors,
        rootScope: rootScope,
        rootGrants: const {'read'},
        mountGrants: {
          mountKey: {'write'},
        },
      );
      expect(decision, isA<Granted>());
    });
  });

  group('collectDagScopeNodes', () {
    test('returns deduplicated outermost-to-innermost shells and configured mounts', () {
      const shellKey = NodeKey('', 'host.shell');
      const configuredMountKey = NodeKey('', 'host.mount.configured');
      const unconfiguredMountKey = NodeKey('', 'host.mount.plain');
      const pageKey = NodeKey('/sub', 'child.page');
      const nestedShellKey = NodeKey('/sub', 'child.shell');

      final descriptors = [
        _descriptor('host', const [
          ShellNodeSpec(id: 'host.shell'),
          MountNodeSpec(id: 'host.mount.configured', addressId: 'child.shell'),
          MountNodeSpec(id: 'host.mount.plain', addressId: 'child.page'),
        ]),
        _descriptor('child', const [
          ShellNodeSpec(id: 'child.shell'),
          PageNodeSpec(id: 'child.page', segments: [LiteralSegment('p')]),
        ]),
      ];

      void shellConfig(MicroScope scope) {}
      void mountConfig(MicroScope scope) {}

      const chain = MatchedChain(
        frames: [pageKey],
        visited: [
          shellKey,
          shellKey, // duplicate should be skipped
          configuredMountKey,
          unconfiguredMountKey, // not in mountScopes -> skipped
          nestedShellKey, // shell without configurator -> still included
          pageKey, // page -> skipped
          configuredMountKey, // duplicate -> skipped
        ],
      );

      final nodes = collectDagScopeNodes(
        chain: chain,
        descriptors: descriptors,
        shellScopes: {shellKey: shellConfig},
        mountScopes: {configuredMountKey: mountConfig},
      );

      expect(nodes.map((n) => n.key).toList(), [
        shellKey,
        configuredMountKey,
        nestedShellKey,
      ]);
      expect(nodes[0].configurator, same(shellConfig));
      expect(nodes[1].configurator, same(mountConfig));
      expect(nodes[2].configurator, isNull);
    });
  });

  group('resolveMfeIdOf', () {
    test('returns null for host nodes and module mfeId for module nodes', () {
      final host = _descriptor('host', const [
        PageNodeSpec(id: 'host.home', segments: [LiteralSegment('home')]),
        PageNodeSpec(id: 'shared', segments: [LiteralSegment('shared')]),
      ]);
      final catalog = _descriptor('catalog', const [
        PageNodeSpec(id: 'shared', segments: [LiteralSegment('s')]),
        PageNodeSpec(id: 'catalog.list', segments: [LiteralSegment('list')]),
      ]);
      final checkout = _descriptor('checkout', const [
        PageNodeSpec(id: 'checkout.cart', segments: [LiteralSegment('cart')]),
      ]);

      expect(
        resolveMfeIdOf(
          host: host,
          modules: [catalog, checkout],
          node: const NodeKey('', 'host.home'),
        ),
        isNull,
      );
      // Host takes precedence over modules when nodeId collides.
      expect(
        resolveMfeIdOf(
          host: host,
          modules: [catalog, checkout],
          node: const NodeKey('/c', 'shared'),
        ),
        isNull,
      );
      expect(
        resolveMfeIdOf(
          host: host,
          modules: [catalog, checkout],
          node: const NodeKey('/c', 'catalog.list'),
        ),
        'catalog',
      );
      expect(
        resolveMfeIdOf(
          host: host,
          modules: [catalog, checkout],
          node: const NodeKey('/chk', 'checkout.cart'),
        ),
        'checkout',
      );
      expect(
        resolveMfeIdOf(
          host: host,
          modules: [catalog, checkout],
          node: const NodeKey('', 'unknown'),
        ),
        isNull,
      );
    });
  });

  group('formatLocationUri', () {
    test('normalizes empty, relative, absolute, and query URIs', () {
      expect(formatLocationUri(Uri.parse('')), '/');
      expect(formatLocationUri(Uri.parse('/')), '/');
      expect(formatLocationUri(Uri.parse('items/42')), '/items/42');
      expect(formatLocationUri(Uri.parse('/items/42')), '/items/42');
      expect(
        formatLocationUri(Uri.parse('/items/42?tab=reviews&sort=asc')),
        '/items/42?tab=reviews&sort=asc',
      );
      expect(formatLocationUri(Uri.parse('items?q=1')), '/items?q=1');
      expect(formatLocationUri(Uri.parse('?foo=bar')), '/?foo=bar');
    });
  });
}
