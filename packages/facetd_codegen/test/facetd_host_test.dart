import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:source_gen/source_gen.dart';
import 'package:test/test.dart';

void main() {
  const catalog = FacetdGraphDescriptor(
    mfeId: 'catalog',
    moduleUri: 'package:catalog_mfe/catalog_module.dart',
    nodes: [
      PageNodeSpec(id: 'catalogPage', segments: [LiteralSegment('catalog')]),
    ],
  );

  HostMount catalogMount({
    String under = 'home',
    bool canonical = false,
    Set<String> grants = const {},
    Set<String> maskCaps = const {},
    Set<String> deniedCaps = const {},
  }) {
    return HostMount(
      descriptorName: 'catalogDescriptor',
      descriptorImport: 'package:catalog_mfe/catalog_module.descriptor.g.dart',
      descriptor: catalog,
      under: under,
      addressId: 'catalog.page',
      canonical: canonical,
      grants: grants,
      maskCaps: maskCaps,
      deniedCaps: deniedCaps,
      deferredPrefix: 'catalog_mfe',
      federationClass: 'CatalogModule',
      moduleUri: catalog.moduleUri,
    );
  }

  HostProgram program({
    List<MicroNodeSpec> hostNodes = const [
      PageNodeSpec(id: 'home', segments: []),
    ],
    List<HostMount> mounts = const [],
    Map<String, Set<String>> addressParams = const {},
  }) {
    return HostProgram(
      className: 'ShowcaseApp',
      libraryUri: 'package:host_shell/app.dart',
      hostNodes: hostNodes,
      mounts: mounts,
      addressParams: addressParams,
    );
  }

  group('emitHostLibrary', () {
    test('emits deferred imports, a required builder, and warm-up', () {
      final source = emitHostLibrary(
        program(
          mounts: [
            catalogMount(canonical: true, grants: {'vip'}),
          ],
        ),
        onWarning: (_) {},
      );

      expect(
        source,
        contains("import 'package:facetd_flutter/facetd_flutter.dart';"),
      );
      expect(source, isNot(contains('package:facetd_flutter/src/')));
      expect(source, isNot(contains('package:facetd_core/src/')));
      expect(
        source,
        contains(
          "import 'package:catalog_mfe/catalog_module.dart' deferred as catalog_mfe;",
        ),
      );
      expect(source, contains('required MicroRouteBuilder homeBuilder'));
      expect(source, contains('Future<void> warmUpFederatedLibraries()'));
      expect(source, contains('catalog_mfe.loadLibrary'));
      expect(source, contains(r'catalog_mfe.$CatalogModuleFederation(scope)'));
      expect(source, contains("NodeKey('', 'mount_0_catalog_page')"));
      expect(source, contains("{'vip'}"));
      expect(source, isNot(contains('mountMaskCaps:')));
      expect(source, isNot(contains('mountDeniedCaps:')));
      expect(
        source,
        contains(
          'Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},',
        ),
      );
      expect(
        source,
        contains(
          'Map<NodeKey, MicroScopeConfigurator> shellScopes = const {},',
        ),
      );
      expect(source, contains('MicroScope? rootScope,'));
      expect(source, contains('mountScopes: mountScopes,'));
      expect(source, contains('shellScopes: shellScopes,'));
      expect(source, contains('rootScope: rootScope,'));
      expect(source, contains('FacetdChunkInstaller? chunkInstaller,'));
      expect(source, contains('chunkInstaller: chunkInstaller,'));
    });

    test('emits mountMaskCaps and mountDeniedCaps when declared on mounts', () {
      final source = emitHostLibrary(
        program(
          mounts: [
            catalogMount(
              grants: {'read', 'write'},
              maskCaps: {'write'},
              deniedCaps: {'delete', 'admin'},
            ),
          ],
        ),
        onWarning: (_) {},
      );

      expect(source, contains('mountMaskCaps: <NodeKey, Set<String>>{'));
      expect(
        source,
        contains("NodeKey('', 'mount_0_catalog_page'): {'write'},"),
      );
      expect(source, contains('mountDeniedCaps: <NodeKey, Set<String>>{'));
      expect(
        source,
        contains("NodeKey('', 'mount_0_catalog_page'): {'admin', 'delete'},"),
      );
      expect(
        source,
        contains(
          "MountNodeSpec(id: 'mount_0_catalog_page', parent: 'home', "
          "addressId: 'catalog.page', maskCaps: {'write'}, "
          "deniedCaps: {'admin', 'delete'})",
        ),
      );
    });

    test('a dangling address fails the build and lists every error', () {
      expect(
        () => emitHostLibrary(
          program(
            hostNodes: const [
              PageNodeSpec(id: 'home', segments: []),
              MountNodeSpec(
                id: 'mount_missing',
                parent: 'home',
                addressId: 'missing.one',
              ),
              MountNodeSpec(
                id: 'mount_other',
                parent: 'home',
                addressId: 'missing.two',
              ),
            ],
          ),
        ),
        throwsA(
          isA<InvalidGenerationSourceError>()
              .having(
                (error) => error.message,
                'message',
                contains('missing.one'),
              )
              .having(
                (error) => error.message,
                'message',
                contains('missing.two'),
              ),
        ),
      );
    });

    test('a mount under an unknown node tells the host to use a group', () {
      expect(
        () => emitHostLibrary(
          program(mounts: [catalogMount(under: 'catalog.product')]),
        ),
        throwsA(
          isA<InvalidGenerationSourceError>().having(
            (error) => error.message,
            'message',
            contains('Use a host GroupNodeSpec to mount at a path.'),
          ),
        ),
      );
    });

    test('a childless group is a warning and still emits', () {
      final warnings = <String>[];
      final source = emitHostLibrary(
        program(
          hostNodes: const [
            PageNodeSpec(id: 'home', segments: []),
            GroupNodeSpec(id: 'emptyGroup', parent: 'home'),
          ],
          mounts: [catalogMount()],
        ),
        onWarning: warnings.add,
      );

      expect(warnings, contains('ChildlessGroup(emptyGroup)'));
      expect(source, contains('class \$ShowcaseAppMicroApp'));
    });

    test('an explicitly canonical mount with missing params fails', () {
      const checkout = FacetdGraphDescriptor(
        mfeId: 'checkout',
        moduleUri: 'package:checkout_mfe/checkout_module.dart',
        nodes: [
          PageNodeSpec(
            id: 'checkoutPage',
            segments: [LiteralSegment('checkout'), ParamSegment('cartId')],
          ),
        ],
      );
      expect(
        () => emitHostLibrary(
          HostProgram(
            className: 'App',
            libraryUri: 'package:host/app.dart',
            hostNodes: const [
              GroupNodeSpec(
                id: 'product',
                segments: [
                  LiteralSegment('catalog'),
                  LiteralSegment('product'),
                  ParamSegment('productId'),
                ],
              ),
            ],
            mounts: [
              HostMount(
                descriptorName: 'checkoutDescriptor',
                descriptorImport:
                    'package:checkout_mfe/checkout_module.descriptor.g.dart',
                descriptor: checkout,
                under: 'product',
                addressId: 'checkout.cart',
                canonical: true,
                grants: {},
                deferredPrefix: 'checkout_mfe',
                federationClass: 'CheckoutModule',
                moduleUri: checkout.moduleUri,
              ),
            ],
            addressParams: const {
              'checkout.cart': {'cartId'},
            },
          ),
        ),
        throwsA(
          isA<InvalidGenerationSourceError>().having(
            (error) => error.message,
            'message',
            contains('ParamMismatch'),
          ),
        ),
      );
    });

    test(
      'forwards initialLocation, grantController, and revocationStrategy',
      () {
        final source = emitHostLibrary(program(), onWarning: (_) {});
        expect(source, contains("String initialLocation = '/',"));
        expect(source, contains('CapabilityGrantController? grantController,'));
        expect(
          source,
          contains(
            'CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),',
          ),
        );
        expect(source, contains('initialLocation: initialLocation,'));
        expect(source, contains('grantController: grantController,'));
        expect(source, contains('revocationStrategy: revocationStrategy,'));
        expect(source, contains('MicroBoundaryErrorBuilder? errorBuilder,'));
        expect(source, contains('errorBuilder: errorBuilder,'));
        expect(source, isNot(contains('fallbackBuilder')));
        expect(source, isNot(contains('shellBuilders:')));
      },
    );

    test(
      'emits shellBuilders only when hostNodes include valid ShellNodeSpec',
      () {
        final source = emitHostLibrary(
          program(
            hostNodes: const [
              PageNodeSpec(id: 'home', segments: []),
              ShellNodeSpec(
                id: 'adminShell',
                segments: [LiteralSegment('admin')],
              ),
            ],
            mounts: [catalogMount(under: 'adminShell', canonical: true)],
          ),
          onWarning: (_) {},
        );
        expect(source, contains('MicroShellBuilder? adminShellShellBuilder,'));
        expect(source, contains('shellBuilders: {'));
        expect(
          source,
          contains(
            "if (adminShellShellBuilder != null) 'adminShell': adminShellShellBuilder,",
          ),
        );
      },
    );
  });
}
