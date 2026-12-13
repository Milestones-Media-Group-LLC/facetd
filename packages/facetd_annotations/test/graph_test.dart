import 'package:facetd_annotations/facetd_annotations.dart';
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

    test('FacetdGraphDescriptor accepts Set<Type> intents and moduleUri', () {
      const desc = FacetdGraphDescriptor(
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
      const desc = FacetdGraphDescriptor(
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
      const desc = FacetdGraphDescriptor(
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
      final segments = [for (var i = 0; i < 12; i++) 'cat$i'];
      final result = match(
        [
          _descriptor('catalog', [
            const GroupNodeSpec(
              id: 'category',
              segments: [
                ParamSegment('slug', type: RegexParam(r'^[a-z0-9-]+$')),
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
      final resolved = match(
        descriptors,
        Uri.parse(path!),
        addressBindings: bindings,
      ) as MatchedChain;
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
          PageNodeSpec(id: 'short', segments: [LiteralSegment('a')]),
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
      const viaA = NodeKey('', 'm1');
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
        const FacetdGraphDescriptor(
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
        const FacetdGraphDescriptor(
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
        const FacetdGraphDescriptor(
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
      final descriptors = <FacetdGraphDescriptor>[
        for (var i = 0; i < layers; i++)
          _descriptor('l$i', [
            const GroupNodeSpec(id: 'lit', segments: [LiteralSegment('x')]),
            MountNodeSpec(id: 'm_lit', parent: 'lit', addressId: 'to_${i + 1}'),
            GroupNodeSpec(id: 'par', segments: [ParamSegment('p$i')]),
            MountNodeSpec(id: 'm_par', parent: 'par', addressId: 'to_${i + 1}'),
          ]),
        _descriptor('l$layers', const [PageNodeSpec(id: 'leaf', segments: [])]),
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

  group('Consuming-cycle _staticSites termination', () {
    test('validate, locate, and pathFor terminate cleanly on self-referential consuming cycle', () {
      final descriptors = [
        _descriptor('categories', const [
          PageNodeSpec(
            id: 'cat.node',
            segments: [ParamSegment('slug', type: ParamType.string)],
          ),
          MountNodeSpec(
            id: 'cat.recurse',
            parent: 'cat.node',
            addressId: 'categories.self',
          ),
        ]),
      ];
      const bindings = {'categories.self': 'categories'};

      final validation = validate(descriptors, addressBindings: bindings);
      expect(validation.isClean, isTrue);
      expect(validation.errors, isEmpty);

      final key = locate(
        descriptors,
        'categories.self',
        params: {'slug': 'books'},
        addressBindings: bindings,
      );
      expect(key, const NodeKey('', 'cat.recurse'));

      final path = pathFor(
        descriptors,
        key,
        params: {'slug': 'books'},
        addressBindings: bindings,
      );
      expect(path, '/books/books');
    });

    test('preserves distinct multi-mount sites when mounting a consuming cycle twice', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(id: 'shop', segments: [LiteralSegment('shop')]),
          MountNodeSpec(id: 'm_shop', parent: 'shop', addressId: 'cats.root'),
          PageNodeSpec(id: 'blog', segments: [LiteralSegment('blog')]),
          MountNodeSpec(id: 'm_blog', parent: 'blog', addressId: 'cats.root'),
        ]),
        _descriptor('categories', const [
          PageNodeSpec(
            id: 'cat.node',
            segments: [ParamSegment('slug', type: ParamType.string)],
          ),
          MountNodeSpec(
            id: 'cat.recurse',
            parent: 'cat.node',
            addressId: 'cats.root',
          ),
        ]),
      ];
      const bindings = {'cats.root': 'categories'};

      final validation = validate(descriptors, addressBindings: bindings);
      expect(validation.isClean, isTrue);
      expect(
        validation.warnings.whereType<AmbiguousLocate>().map(
          (w) => w.addressId,
        ),
        contains('cats.root'),
      );

      final shopKey = locate(
        descriptors,
        'cats.root',
        addressBindings: bindings,
        via: const NodeKey('', 'm_shop'),
      );
      final blogKey = locate(
        descriptors,
        'cats.root',
        addressBindings: bindings,
        via: const NodeKey('', 'm_blog'),
      );
      expect(shopKey, const NodeKey('', 'm_shop'));
      expect(blogKey, const NodeKey('', 'm_blog'));
    });
  });

  group('MatchedFrame and resolvedFrames', () {
    test('populates resolvedFrames with concreteLocation, pathParams, spec, and ownerMfeId', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(
            id: 'host.section',
            segments: [
              LiteralSegment('s'),
              ParamSegment('sectionId', type: ParamType.integer),
            ],
          ),
          MountNodeSpec(
            id: 'host.mount',
            parent: 'host.section',
            addressId: 'items.root',
          ),
        ]),
        _descriptor('items', const [
          GroupNodeSpec(id: 'items.group', segments: [LiteralSegment('item')]),
          PageNodeSpec(
            id: 'items.detail',
            parent: 'items.group',
            segments: [ParamSegment('itemId', type: ParamType.string)],
          ),
        ]),
      ];
      const bindings = {'items.root': 'items'};

      final result = match(
        descriptors,
        Uri.parse('/s/42/item/sku-9'),
        addressBindings: bindings,
      );
      expect(result, isA<MatchedChain>());
      final chain = result as MatchedChain;
      expect(chain.frames, hasLength(2));
      expect(chain.resolvedFrames, hasLength(2));

      final f0 = chain.resolvedFrames[0];
      expect(f0.key, chain.frames[0]);
      expect(f0.concreteLocation, '/s/42');
      expect(f0.pathParams, {'sectionId': 42});
      expect(f0.spec.id, 'host.section');
      expect(f0.ownerMfeId, 'host');

      final f1 = chain.resolvedFrames[1];
      expect(f1.key, chain.frames[1]);
      expect(f1.concreteLocation, '/s/42/item/sku-9');
      expect(f1.pathParams, {'sectionId': 42, 'itemId': 'sku-9'});
      expect(f1.spec.id, 'items.detail');
      expect(f1.ownerMfeId, 'items');
    });

    test('empty-segment root page has concreteLocation "/"', () {
      final result = match([
        _descriptor('host', const [PageNodeSpec(id: 'root', segments: [])]),
      ], Uri.parse('/'));
      final chain = result as MatchedChain;
      expect(chain.resolvedFrames.single.concreteLocation, '/');
      expect(chain.resolvedFrames.single.pathParams, isEmpty);
      expect(chain.resolvedFrames.single.ownerMfeId, 'host');
    });

    test(
      'consuming cycle preserves per-frame concreteLocation and pathParams',
      () {
        final descriptors = [
          _descriptor('categories', const [
            PageNodeSpec(id: 'cat.node', segments: [ParamSegment('slug')]),
            MountNodeSpec(
              id: 'cat.recurse',
              parent: 'cat.node',
              addressId: 'self',
            ),
          ]),
        ];
        final result = match(
          descriptors,
          Uri.parse('/a/b/c'),
          addressBindings: const {'self': 'categories'},
        );
        final chain = result as MatchedChain;
        expect(chain.resolvedFrames.map((f) => f.concreteLocation), [
          '/a',
          '/a/b',
          '/a/b/c',
        ]);
        expect(chain.resolvedFrames.map((f) => f.pathParams['slug']), [
          'a',
          'b',
          'c',
        ]);
      },
    );
  });

  group('True mostSpecific ranking and rootDescriptors isolation', () {
    test('ranks Literal > typed param (int/uuid/regex) > StringParam regardless of declaration order', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(
            id: 'str',
            segments: [ParamSegment('x', type: ParamType.string)],
          ),
          PageNodeSpec(
            id: 'int',
            segments: [ParamSegment('x', type: ParamType.integer)],
          ),
          PageNodeSpec(id: 'lit', segments: [LiteralSegment('42')]),
        ]),
      ];

      final hitLit = match(
        descriptors,
        Uri.parse('/42'),
        mostSpecific: true,
      ) as MatchedChain;
      expect(hitLit.frames.single.nodeId, 'lit');

      final hitInt = match(
        descriptors,
        Uri.parse('/99'),
        mostSpecific: true,
      ) as MatchedChain;
      expect(hitInt.frames.single.nodeId, 'int');

      final hitStr = match(
        descriptors,
        Uri.parse('/abc'),
        mostSpecific: true,
      ) as MatchedChain;
      expect(hitStr.frames.single.nodeId, 'str');
    });

    test('ranks lexicographically left-to-right and breaks ties by declaration order', () {
      final descriptors = [
        _descriptor('host', const [
          PageNodeSpec(
            id: 'param_then_lit',
            segments: [ParamSegment('a'), LiteralSegment('b')],
          ),
          PageNodeSpec(
            id: 'lit_then_param',
            segments: [LiteralSegment('a'), ParamSegment('b')],
          ),
        ]),
      ];
      final hit = match(
        descriptors,
        Uri.parse('/a/b'),
        mostSpecific: true,
      ) as MatchedChain;
      expect(hit.frames.single.nodeId, 'lit_then_param');

      final tiedDescriptors = [
        _descriptor('host', const [
          PageNodeSpec(
            id: 'first',
            segments: [ParamSegment('a', type: ParamType.integer)],
          ),
          PageNodeSpec(
            id: 'second',
            segments: [ParamSegment('b', type: RegexParam(r'^\d+$'))],
          ),
        ]),
      ];
      final tie = match(
        tiedDescriptors,
        Uri.parse('/7'),
        mostSpecific: true,
      ) as MatchedChain;
      expect(tie.frames.single.nodeId, 'first');
    });

    test('12-layer diamond DAG with param-before-literal still finds all-literal path without blowup', () {
      const layers = 12;
      final descriptors = <FacetdGraphDescriptor>[
        for (var i = 0; i < layers; i++)
          _descriptor('l$i', [
            GroupNodeSpec(id: 'par_$i', segments: [ParamSegment('p$i')]),
            MountNodeSpec(
              id: 'm_par_$i',
              parent: 'par_$i',
              addressId: 'to_${i + 1}',
            ),
            GroupNodeSpec(id: 'lit_$i', segments: const [LiteralSegment('s')]),
            MountNodeSpec(
              id: 'm_lit_$i',
              parent: 'lit_$i',
              addressId: 'to_${i + 1}',
            ),
          ]),
        _descriptor('l$layers', const [
          PageNodeSpec(id: 'sink', segments: [LiteralSegment('end')]),
        ]),
      ];
      final bindings = {
        for (var i = 0; i < layers; i++) 'to_${i + 1}': 'l${i + 1}',
      };
      final uri = Uri.parse('/${List.filled(layers, 's').join('/')}/end');

      final result = match(
        descriptors,
        uri,
        addressBindings: bindings,
        mostSpecific: true,
      );
      expect(result, isA<MatchedChain>());
      final chain = result as MatchedChain;
      expect(chain.frames.single.nodeId, 'sink');
      expect(chain.params, isEmpty);
      for (var i = 0; i < layers; i++) {
        expect(chain.visited.any((k) => k.nodeId == 'lit_$i'), isTrue);
      }

      // Miss URI on 12-layer diamond DAG also terminates quickly via failed-state memoization.
      final miss = match(
        descriptors,
        Uri.parse('/${List.filled(layers, 's').join('/')}/nope'),
        addressBindings: bindings,
        mostSpecific: true,
      );
      expect(miss, isA<NoMatch>());
    });

    test('rootDescriptors restricts top-level matching while preserving mounted targets', () {
      final host = _descriptor('host', const [
        PageNodeSpec(id: 'host.home', segments: [LiteralSegment('home')]),
        GroupNodeSpec(id: 'host.sub', segments: [LiteralSegment('sub')]),
        MountNodeSpec(
          id: 'host.mount',
          parent: 'host.sub',
          addressId: 'child.root',
        ),
      ]);
      final child = _descriptor('child', const [
        PageNodeSpec(id: 'child.page', segments: [LiteralSegment('page')]),
      ]);
      final all = [host, child];
      const bindings = {'child.root': 'child'};

      // Default (rootDescriptors == null): child.page is reachable directly at /page.
      expect(
        match(all, Uri.parse('/page'), addressBindings: bindings),
        isA<MatchedChain>(),
      );

      // Isolated to host root: /page does not match, /sub/page matches via mount.
      expect(
        match(
          all,
          Uri.parse('/page'),
          addressBindings: bindings,
          rootDescriptors: [host],
        ),
        isA<NoMatch>(),
      );
      final viaMount = match(
        all,
        Uri.parse('/sub/page'),
        addressBindings: bindings,
        rootDescriptors: [host],
      );
      expect(viaMount, isA<MatchedChain>());
      expect((viaMount as MatchedChain).frames.single.nodeId, 'child.page');

      // Empty rootDescriptors yields NoMatch.
      expect(
        match(
          all,
          Uri.parse('/home'),
          addressBindings: bindings,
          rootDescriptors: const [],
        ),
        isA<NoMatch>(),
      );
    });
  });

  group('nearbyMfeIds', () {
    test('returns distinct reachable mfeIds within hops excluding origin', () {
      final descriptors = [
        _descriptor('host', const [
          ShellNodeSpec(id: 'host.shell'),
          PageNodeSpec(
            id: 'host.home',
            parent: 'host.shell',
            segments: [LiteralSegment('home')],
          ),
          MountNodeSpec(
            id: 'host.m1',
            parent: 'host.shell',
            addressId: 'a.root',
          ),
          GroupNodeSpec(id: 'host.grp', parent: 'host.shell'),
          MountNodeSpec(id: 'host.m2', parent: 'host.grp', addressId: 'b.root'),
        ]),
        _descriptor('mfe_a', const [
          PageNodeSpec(id: 'a.home', segments: [LiteralSegment('a')]),
          MountNodeSpec(id: 'a.to_c', parent: 'a.home', addressId: 'c.root'),
        ]),
        _descriptor('mfe_b', const [
          PageNodeSpec(id: 'b.home', segments: [LiteralSegment('b')]),
          MountNodeSpec(
            id: 'b.back_host',
            parent: 'b.home',
            addressId: 'host.root',
          ),
        ]),
        _descriptor('mfe_c', const [
          PageNodeSpec(id: 'c.home', segments: [LiteralSegment('c')]),
        ]),
      ];
      const bindings = {
        'a.root': 'mfe_a',
        'b.root': 'mfe_b',
        'c.root': 'mfe_c',
        'host.root': 'host',
      };

      expect(
        nearbyMfeIds(
          descriptors,
          bindings,
          const NodeKey('', 'host.home'),
          hops: 0,
        ),
        isEmpty,
      );
      expect(
        nearbyMfeIds(
          descriptors,
          bindings,
          const NodeKey('', 'host.home'),
          hops: 1,
        ),
        {'mfe_a', 'mfe_b'},
      );
      expect(
        nearbyMfeIds(
          descriptors,
          bindings,
          const NodeKey('', 'host.home'),
          hops: 2,
        ),
        {'mfe_a', 'mfe_b', 'mfe_c'},
      );
      expect(
        nearbyMfeIds(descriptors, bindings, const NodeKey('', 'unknown.node')),
        isEmpty,
      );
    });
  });

  group('Mount maskCaps/deniedCaps and evaluateAcl', () {
    test('Mount and MountNodeSpec expose maskCaps and deniedCaps', () {
      final desc = _descriptor('child', const []);
      final m = Mount(
        desc,
        under: 'host.root',
        addressId: 'child.root',
        grants: const {'read'},
        maskCaps: const {'admin'},
        deniedCaps: const {'danger'},
      );
      expect(m.maskCaps, {'admin'});
      expect(m.deniedCaps, {'danger'});

      const spec = MountNodeSpec(
        id: 'm1',
        addressId: 'child.root',
        maskCaps: {'admin'},
        deniedCaps: {'danger'},
      );
      expect(spec.maskCaps, {'admin'});
      expect(spec.deniedCaps, {'danger'});
    });

    test('evaluateAcl handles grants, mountMaskCaps, mountDeniedCaps, and scopedGrants.denied', () {
      const mountKey = NodeKey('', 'host.mount');
      const unvisitedMountKey = NodeKey('', 'host.other_mount');
      const chain = MatchedChain(
        frames: [NodeKey('/sub', 'child.page')],
        visited: [
          NodeKey('', 'host.sub'),
          mountKey,
          NodeKey('/sub', 'child.page'),
        ],
        requiredCaps: {'read', 'write'},
      );

      // Granted when root + scoped + visited mount grants satisfy requiredCaps.
      final granted = evaluateAcl(
        chain: chain,
        rootGrants: const {'read'},
        scopedGrants: const CapabilityGrants({'extra'}),
        mountGrants: {
          mountKey: {'write'},
        },
        mountMaskCaps: {
          unvisitedMountKey: {'read'},
        },
        mountDeniedCaps: {
          unvisitedMountKey: {'read'},
        },
      );
      expect(granted, isA<Granted>());

      // mountMaskCaps strips held cap -> appears in missing, not explicitlyDenied.
      final masked = evaluateAcl(
        chain: chain,
        rootGrants: const {'read', 'write'},
        mountMaskCaps: {
          mountKey: {'write'},
        },
      );
      expect(masked, isA<Denied>());
      final maskedDenied = masked as Denied;
      expect(maskedDenied.missing, {'write'});
      expect(maskedDenied.explicitlyDenied, isEmpty);

      // mountDeniedCaps on a held cap -> appears in explicitlyDenied even if not required.
      final mountDenied = evaluateAcl(
        chain: chain,
        rootGrants: const {'read', 'write', 'banned'},
        mountDeniedCaps: {
          mountKey: {'banned'},
        },
      );
      expect(mountDenied, isA<Denied>());
      final md = mountDenied as Denied;
      expect(md.missing, isEmpty);
      expect(md.explicitlyDenied, {'banned'});

      // scopedGrants.denied overrides held cap when required -> in both missing and explicitlyDenied.
      final scopedDenied = evaluateAcl(
        chain: chain,
        rootGrants: const {'read', 'write'},
        scopedGrants: const CapabilityGrants(
          {'write'},
          denied: {'write', 'unrelated'},
        ),
      );
      expect(scopedDenied, isA<Denied>());
      final sd = scopedDenied as Denied;
      expect(sd.missing, {'write'});
      expect(sd.explicitlyDenied, {'write'});
    });
  });
}

FacetdGraphDescriptor _descriptor(String id, List<MicroNodeSpec> nodes) {
  return FacetdGraphDescriptor(
    mfeId: id,
    moduleUri: 'package:$id/$id.dart',
    nodes: nodes,
  );
}

List<FacetdGraphDescriptor> _dag() {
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
