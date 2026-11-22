import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:test/test.dart';

void main() {
  group('MicroNodeSpec hierarchy', () {
    test('PageNodeSpec is const-constructible and exhaustive', () {
      const MicroNodeSpec node = PageNodeSpec(
        id: 'catalog.product',
        segments: [
          LiteralSegment('catalog'),
          LiteralSegment('product'),
          ParamSegment('productId', type: ParamType.string),
        ],
        transition: MicroTransition.fade,
      );
      expect(node.id, 'catalog.product');
      expect(
        node,
        isA<PageNodeSpec>()
            .having((p) => p.segments.length, 'segments', 3)
            .having((p) => p.transition, 'transition', MicroTransition.fade),
      );

      // Exhaustive switch over the sealed supertype (INV-03).
      final label = switch (node) {
        PageNodeSpec() => 'page',
        MountNodeSpec() => 'mount',
        RedirectNodeSpec() => 'redirect',
        GroupNodeSpec() => 'group',
        ShellNodeSpec() => 'shell',
      };
      expect(label, 'page');
    });

    test('GroupNodeSpec supports zero segments', () {
      const group = GroupNodeSpec(
        id: 'catalog.root',
        requiredCaps: {'view_catalog'},
      );
      expect(group.segments, isEmpty);
      expect(group.requiredCaps, {'view_catalog'});
    });

    test('MfeGraphDescriptor accepts Set<Type> intents and moduleUri', () {
      const desc = MfeGraphDescriptor(
        mfeId: 'catalog',
        moduleUri: 'package:catalog_mfe/catalog_module.dart',
        intents: {MicroIntent, MicroResult}, // type literals
        nodes: [
          PageNodeSpec(
            id: 'catalog.home',
            segments: [LiteralSegment('catalog')],
          ),
        ],
      );
      expect(desc.moduleUri, contains('catalog_module'));
      expect(desc.intents, isNotEmpty);
    });
  });

  group('validate', () {
    test('detects IdClash within a descriptor', () {
      const desc = MfeGraphDescriptor(
        mfeId: 'test',
        moduleUri: 'package:test/mod.dart',
        nodes: [
          PageNodeSpec(id: 'dup', segments: [LiteralSegment('a')]),
          PageNodeSpec(id: 'dup', segments: [LiteralSegment('b')]),
        ],
      );
      final result = validate([desc]);
      expect(result.errors, hasLength(1));
      expect(result.errors.first, isA<IdClash>());
      expect(result.isClean, isFalse);
    });

    test('warns on ChildlessGroup', () {
      const desc = MfeGraphDescriptor(
        mfeId: 'test',
        moduleUri: 'package:test/mod.dart',
        nodes: [GroupNodeSpec(id: 'empty')],
      );
      final result = validate([desc]);
      expect(result.errors, isEmpty);
      expect(result.warnings, hasLength(1));
      expect(result.warnings.first, isA<ChildlessGroup>());
    });
  });

  group('NodeKey & MatchResult', () {
    test('NodeKey equality is mount-instance aware', () {
      const a = NodeKey('/host', 'catalog.product');
      const b = NodeKey('/host', 'catalog.product');
      const c = NodeKey('/other', 'catalog.product');
      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('unknown path is NoMatch', () {
      final result = match(const [], Uri.parse('/catalog'));
      expect(result, isA<NoMatch>());
    });
  });

  group('match', () {
    test('shell emits no frame and is visited', () {
      final result = match([
        _descriptor('host', [
          const ShellNodeSpec(id: 'shell', segments: [LiteralSegment('app')]),
          const PageNodeSpec(
            id: 'home',
            parent: 'shell',
            segments: [LiteralSegment('home')],
          ),
        ]),
      ], Uri.parse('/app/home'));
      expect(result, isA<MatchedChain>());
      final chain = result as MatchedChain;
      expect(chain.frames.map((f) => f.nodeId), ['home']);
      expect(chain.visited.map((n) => n.nodeId), ['shell', 'home']);
    });

    test('group unions caps and emits no frame', () {
      final result = match([
        _descriptor('host', [
          const GroupNodeSpec(id: 'wrap', requiredCaps: {'view'}),
          const PageNodeSpec(
            id: 'home',
            parent: 'wrap',
            segments: [LiteralSegment('home')],
            requiredCaps: {'read'},
          ),
        ]),
      ], Uri.parse('/home'));
      expect(result, isA<MatchedChain>());
      final chain = result as MatchedChain;
      expect(chain.frames.map((frame) => frame.nodeId), ['home']);
      expect(chain.visited.map((node) => node.nodeId), ['wrap', 'home']);
      expect(chain.requiredCaps, {'view', 'read'});
    });

    test('same address under two parents keeps distinct NodeKeys', () {
      final descriptors = _dag();
      final bindings = {'item': 'items'};

      final viaA = match(
        descriptors,
        Uri.parse('/a/item'),
        addressBindings: bindings,
      );
      final viaB = match(
        descriptors,
        Uri.parse('/b/item'),
        addressBindings: bindings,
      );

      expect(viaA, isA<MatchedChain>());
      expect(viaB, isA<MatchedChain>());
      final chainA = viaA as MatchedChain;
      final chainB = viaB as MatchedChain;
      expect(chainA.frames.map((frame) => frame.nodeId), ['a', 'item']);
      expect(chainB.frames.map((frame) => frame.nodeId), ['b', 'item']);
      expect(chainA.frames.last.mountPath, '/a');
      expect(chainB.frames.last.mountPath, '/b');
      expect(chainA.frames.last, isNot(chainB.frames.last));
      expect(chainA.visited.map((node) => node.nodeId), contains('m1'));
      expect(chainB.visited.map((node) => node.nodeId), contains('m2'));
    });

    test('regex ParamType binds a deep category tree', () {
      final segments = [
        for (var i = 0; i < 12; i++) 'cat$i',
      ];
      final result = match(
        [
          _descriptor('catalog', [
            GroupNodeSpec(
              id: 'category',
              segments: [
                ParamSegment(
                  'slug',
                  type: const RegexParam(r'^[a-z0-9-]+$'),
                ),
              ],
            ),
            const PageNodeSpec(id: 'leaf', parent: 'category', segments: []),
            const MountNodeSpec(
              id: 'nest',
              parent: 'category',
              addressId: 'self',
            ),
          ]),
        ],
        Uri.parse('/${segments.join('/')}'),
        addressBindings: {'self': 'catalog'},
      );
      expect(result, isA<MatchedChain>());
      final chain = result as MatchedChain;
      expect(chain.frames.single.nodeId, 'leaf');
      expect(chain.params['slug'], 'cat11');
      expect(
        chain.visited.where((node) => node.nodeId == 'category'),
        hasLength(12),
      );
    });

    test('consuming cycle resolves a 50-segment url', () {
      final names = [for (var i = 0; i < 50; i++) 'n$i'];
      final result = match(
        [
          _descriptor('cats', [
            const GroupNodeSpec(
              id: 'cat',
              segments: [ParamSegment('name')],
              requiredCaps: {'walk'},
            ),
            const PageNodeSpec(id: 'leaf', parent: 'cat', segments: []),
            const MountNodeSpec(id: 'nest', parent: 'cat', addressId: 'loop'),
          ]),
        ],
        Uri.parse('/${names.join('/')}'),
        addressBindings: {'loop': 'cats'},
      );
      expect(result, isA<MatchedChain>());
      final chain = result as MatchedChain;
      expect(chain.frames.single.nodeId, 'leaf');
      expect(chain.params['name'], 'n49');
      expect(chain.requiredCaps, {'walk'});
      expect(
        chain.visited.where((node) => node.nodeId == 'cat'),
        hasLength(50),
      );
      expect(
        chain.visited.where((node) => node.nodeId == 'nest'),
        hasLength(49),
      );
    });

    test('redirect rewrites to the target node', () {
      final descriptors = [
        _descriptor('host', const [
          RedirectNodeSpec(
            id: 'old',
            segments: [LiteralSegment('old')],
            toNodeId: 'neu',
          ),
          PageNodeSpec(id: 'neu', segments: [LiteralSegment('neu')]),
        ]),
      ];
      final redirected = match(descriptors, Uri.parse('/old?x=1'));
      expect(redirected, isA<RedirectTo>());
      final location = (redirected as RedirectTo).location;
      expect(location.path, '/neu');
      expect(location.query, 'x=1');
      final landed = match(descriptors, location);
      expect((landed as MatchedChain).frames.single.nodeId, 'neu');
    });

    test('locate round-trips through the canonical mount', () {
      final descriptors = _dag();
      final bindings = {'item': 'items'};
      const canonical = NodeKey('', 'm1');
      final key = locate(
        descriptors,
        'item',
        addressBindings: bindings,
        canonicalMounts: {canonical},
      );
      expect(key, canonical);
      final path = pathFor(descriptors, key, addressBindings: bindings);
      expect(path, '/a/item');
      final resolved =
          match(descriptors, Uri.parse(path!), addressBindings: bindings)
              as MatchedChain;
      expect(resolved.visited.map((node) => node.nodeId), contains('m1'));
      expect(resolved.frames.last.mountPath, '/a');
    });
  });

  group('locate', () {
    test('throws AmbiguousLocate when two mounts can bind', () {
      expect(
        () => locate(_dag(), 'item', addressBindings: {'item': 'items'}),
        throwsA(isA<AmbiguousLocate>()),
      );
    });

    test('throws ParamMismatch when the canonical mount cannot bind', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(
            id: 'byId',
            segments: [ParamSegment('id', type: ParamType.integer)],
          ),
          MountNodeSpec(id: 'm', parent: 'byId', addressId: 'item'),
        ]),
        _descriptor('items', const [
          PageNodeSpec(id: 'item', segments: [LiteralSegment('item')]),
        ]),
      ];
      expect(
        () => locate(
          descriptors,
          'item',
          addressBindings: {'item': 'items'},
          canonicalMounts: {const NodeKey('', 'm')},
        ),
        throwsA(isA<ParamMismatch>()),
      );
      final key = locate(
        descriptors,
        'item',
        params: {'id': 7},
        addressBindings: {'item': 'items'},
        canonicalMounts: {const NodeKey('', 'm')},
      );
      expect(key.nodeId, 'm');
    });
  });

  group('validate errors and warnings', () {
    test('rejects a zero-consumption cycle', () {
      final result = validate(
        [
          _descriptor('loop', const [
            MountNodeSpec(id: 'm', addressId: 'self'),
          ]),
        ],
        addressBindings: {'self': 'loop'},
      );
      expect(result.errors.whereType<NonConsumingCycle>(), isNotEmpty);
    });

    test('rejects a redirect cycle and a dangling address', () {
      final result = validate([
        _descriptor('host', const [
          RedirectNodeSpec(
            id: 'a',
            segments: [LiteralSegment('a')],
            toNodeId: 'b',
          ),
          RedirectNodeSpec(
            id: 'b',
            segments: [LiteralSegment('b')],
            toNodeId: 'a',
          ),
          MountNodeSpec(id: 'gone', addressId: 'missing'),
          PageNodeSpec(
            id: 'hidden',
            parent: 'a',
            segments: [LiteralSegment('nope')],
          ),
          PageNodeSpec(id: 'wild', segments: [ParamSegment('x')]),
          PageNodeSpec(id: 'fixed', segments: [LiteralSegment('fixed')]),
        ]),
      ]);
      expect(result.errors.whereType<RedirectCycle>(), isNotEmpty);
      expect(result.errors.whereType<DanglingAddress>(), isNotEmpty);
      expect(
        result.warnings.whereType<UnreachableChild>().map((w) => w.nodeId),
        ['hidden'],
      );
      expect(
        result.warnings.whereType<ShadowedNode>().map((w) => w.nodeId),
        contains('fixed'),
      );
    });

    test(
      'warns on ambiguous locate and errors on canonical param mismatch',
      () {
        final open = validate(_dag(), addressBindings: {'item': 'items'});
        expect(open.warnings.whereType<AmbiguousLocate>(), isNotEmpty);
        expect(open.errors.whereType<ParamMismatch>(), isEmpty);

        final descriptors = [
          _descriptor('host', const [
            PageNodeSpec(id: 'byId', segments: [ParamSegment('id')]),
            MountNodeSpec(id: 'm', parent: 'byId', addressId: 'item'),
            PageNodeSpec(id: 'other', segments: [LiteralSegment('other')]),
            MountNodeSpec(id: 'n', parent: 'other', addressId: 'item'),
          ]),
          _descriptor('items', const [
            PageNodeSpec(id: 'item', segments: [LiteralSegment('item')]),
          ]),
        ];
        final result = validate(
          descriptors,
          addressBindings: {'item': 'items'},
          canonicalMounts: {const NodeKey('', 'm')},
          addressParams: {'item': {}},
        );
        expect(result.errors.whereType<ParamMismatch>(), isNotEmpty);
        expect(result.warnings.whereType<AmbiguousLocate>(), isEmpty);
      },
    );
  });

  group('M18.2 mostSpecific and locate(via:)', () {
    test('mostSpecific prefers the longer match', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(
            id: 'short',
            segments: [LiteralSegment('a')],
          ),
          PageNodeSpec(
            id: 'long',
            segments: [LiteralSegment('a'), LiteralSegment('b')],
          ),
        ]),
      ];
      final specific = match(
        descriptors,
        Uri.parse('/a/b'),
        mostSpecific: true,
      );
      expect(specific, isA<MatchedChain>());
      expect((specific as MatchedChain).frames.single.nodeId, 'long');
    });

    test('locate(via:) disambiguates mounts', () {
      final descriptors = _dag();
      final bindings = {'item': 'items'};
      // m1's NodeKey is (empty mountPath, 'm1') — the mount itself sits at the host root.
      final viaA = const NodeKey('', 'm1');
      final key = locate(
        descriptors,
        'item',
        addressBindings: bindings,
        via: viaA,
      );
      expect(key, viaA);
    });
  });

  group('RegexParam (M18.5)', () {
    test('binds when pattern matches', () {
      final descriptors = [
        MfeGraphDescriptor(
          mfeId: 'catalog',
          moduleUri: 'package:catalog/catalog.dart',
          nodes: [
            PageNodeSpec(
              id: 'category',
              segments: [
                LiteralSegment('cat'),
                ParamSegment('slug', type: RegexParam(r'^[a-z0-9-]+$')),
              ],
            ),
          ],
        ),
      ];
      final hit = match(descriptors, Uri.parse('/cat/electronics'));
      expect(hit, isA<MatchedChain>());
      expect((hit as MatchedChain).params['slug'], 'electronics');
    });

    test('rejects non-matching segment', () {
      final descriptors = [
        MfeGraphDescriptor(
          mfeId: 'catalog',
          moduleUri: 'package:catalog/catalog.dart',
          nodes: [
            PageNodeSpec(
              id: 'category',
              segments: [
                LiteralSegment('cat'),
                ParamSegment('slug', type: RegexParam(r'^[a-z0-9-]+$')),
              ],
            ),
          ],
        ),
      ];
      final miss = match(descriptors, Uri.parse('/cat/Electronics!'));
      expect(miss, isA<NoMatch>());
    });

    test('validate rejects ill-formed regex', () {
      final descriptors = [
        MfeGraphDescriptor(
          mfeId: 'bad',
          moduleUri: 'package:bad/bad.dart',
          nodes: [
            PageNodeSpec(
              id: 'node',
              segments: [ParamSegment('x', type: RegexParam(r'['))],
            ),
          ],
        ),
      ];
      final validation = validate(descriptors);
      expect(validation.errors, isNotEmpty);
      expect(validation.errors.any((e) => e is InvalidRegexParam), isTrue);
    });
  });

  group('maxStates budget guard (M19.4)', () {
    test('maxStates: 0 returns MatchBudgetExceeded(0)', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(id: 'home', segments: [LiteralSegment('home')]),
        ]),
      ];
      final result = match(descriptors, Uri.parse('/home'), maxStates: 0);
      expect(
        result,
        isA<MatchBudgetExceeded>().having((r) => r.limit, 'limit', 0),
      );

      final emptyResult = match(const [], Uri.parse('/home'), maxStates: 0);
      expect(
        emptyResult,
        isA<MatchBudgetExceeded>().having((r) => r.limit, 'limit', 0),
      );
    });

    test('exceeding maxStates on a deep consuming cycle returns MatchBudgetExceeded', () {
      final descriptors = [
        _descriptor('cats', const [
          GroupNodeSpec(id: 'cat', segments: [ParamSegment('name')]),
          PageNodeSpec(id: 'leaf', parent: 'cat', segments: []),
          MountNodeSpec(id: 'nest', parent: 'cat', addressId: 'loop'),
        ]),
      ];
      final url = Uri.parse(
        '/${[for (var i = 0; i < 30; i++) 'n$i'].join('/')}',
      );
      const bindings = {'loop': 'cats'};

      final exceeded = match(
        descriptors,
        url,
        addressBindings: bindings,
        maxStates: 10,
      );
      expect(
        exceeded,
        isA<MatchBudgetExceeded>().having((r) => r.limit, 'limit', 10),
      );

      final generous = match(
        descriptors,
        url,
        addressBindings: bindings,
        maxStates: 200,
      );
      expect(generous, isA<MatchedChain>());
      expect((generous as MatchedChain).frames.single.nodeId, 'leaf');

      final unbounded = match(descriptors, url, addressBindings: bindings);
      expect(unbounded, isA<MatchedChain>());
      expect((unbounded as MatchedChain).frames.single.nodeId, 'leaf');
    });

    test('exceeding maxStates on a diamond DAG with mostSpecific returns MatchBudgetExceeded', () {
      const layers = 6;
      final descriptors = <MfeGraphDescriptor>[
        for (var i = 0; i < layers; i++)
          _descriptor('l$i', [
            const GroupNodeSpec(
              id: 'lit',
              segments: [LiteralSegment('x')],
            ),
            MountNodeSpec(id: 'm_lit', parent: 'lit', addressId: 'to_${i + 1}'),
            GroupNodeSpec(
              id: 'par',
              segments: [ParamSegment('p$i')],
            ),
            MountNodeSpec(id: 'm_par', parent: 'par', addressId: 'to_${i + 1}'),
          ]),
        _descriptor('l$layers', const [
          PageNodeSpec(id: 'leaf', segments: []),
        ]),
      ];
      final bindings = <String, String>{
        for (var i = 0; i < layers; i++) 'to_${i + 1}': 'l${i + 1}',
      };
      final url = Uri.parse('/${List.filled(layers, 'x').join('/')}');

      final exceeded = match(
        descriptors,
        url,
        addressBindings: bindings,
        mostSpecific: true,
        maxStates: 20,
      );
      expect(
        exceeded,
        isA<MatchBudgetExceeded>().having((r) => r.limit, 'limit', 20),
      );

      final generous = match(
        descriptors,
        url,
        addressBindings: bindings,
        mostSpecific: true,
        maxStates: 1000,
      );
      expect(generous, isA<MatchedChain>());
      expect((generous as MatchedChain).frames.single.nodeId, 'leaf');

      final unbounded = match(
        descriptors,
        url,
        addressBindings: bindings,
        mostSpecific: true,
      );
      expect(unbounded, isA<MatchedChain>());
      expect((unbounded as MatchedChain).frames.single.nodeId, 'leaf');
    });
  });
}

MfeGraphDescriptor _descriptor(String id, List<MicroNodeSpec> nodes) {
  return MfeGraphDescriptor(
    mfeId: id,
    moduleUri: 'package:$id/${id}.dart',
    nodes: nodes,
  );
}

List<MfeGraphDescriptor> _dag() {
  return [
    _descriptor('host', const [
      PageNodeSpec(id: 'a', segments: [LiteralSegment('a')]),
      MountNodeSpec(id: 'm1', parent: 'a', addressId: 'item'),
      PageNodeSpec(id: 'b', segments: [LiteralSegment('b')]),
      MountNodeSpec(id: 'm2', parent: 'b', addressId: 'item'),
    ]),
    _descriptor('items', const [
      PageNodeSpec(id: 'item', segments: [LiteralSegment('item')]),
    ]),
  ];
}
