import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_codegen/mfe_codegen.dart';
import 'package:mfe_jaspr_codegen/mfe_jaspr_codegen.dart';
import 'package:source_gen/source_gen.dart';
import 'package:test/test.dart';

void main() {
  test('federation emitter wraps routes in JasprMicroBoundary', () {
    final source = const JasprFederationEmitter().emit(
      className: 'CatalogPage',
      mfeId: 'catalog',
      hasOnRegisterHook: true,
      requires: const {'catalog': '^1.0.0'},
      routes: const [
        MfeRouteSpec(
          methodName: 'product',
          isStatic: false,
          path: '/catalog/product/:productId',
          parameters: [
            MfeParamSpec.context(),
            MfeParamSpec(
              name: 'productId',
              extractedName: 'productId',
              typeName: 'String',
              isPathParam: true,
            ),
          ],
        ),
      ],
    );

    expect(source, contains('implements JasprMicroModule'));
    expect(source, contains('JasprMicroBoundary('));
    expect(source, contains('scope: scope.createChildScope()'));
    expect(source, contains("mfeId: mfeId"));
    expect(source, contains("routeName: '/catalog/product/:productId'"));
    expect(source, contains('CatalogPage().product(context, productId)'));
    expect(source, contains("'catalog': '^1.0.0'"));
    expect(source, isNot(contains('package:flutter')));
    expect(RegExp(r'(?<!Jaspr)MicroBoundary\(').hasMatch(source), isFalse);
  });

  test('host emitter writes a JasprMicroApp over deferred libraries', () {
    final source = emitJasprHostLibrary(
      HostProgram(
        className: 'ShopHost',
        libraryUri: 'package:host_shell/host.dart',
        hostNodes: const [
          GroupNodeSpec(id: 'app', segments: [LiteralSegment('app')]),
        ],
        mounts: [
          HostMount(
            descriptorName: 'catalogDescriptor',
            descriptorImport:
                'package:catalog_mfe/catalog_module.descriptor.g.dart',
            descriptor: const MfeGraphDescriptor(
              mfeId: 'catalog',
              moduleUri: 'package:catalog_mfe/catalog_module.dart',
              nodes: [
                PageNodeSpec(
                  id: 'product',
                  segments: [LiteralSegment('product')],
                ),
              ],
            ),
            under: 'app',
            addressId: 'catalog',
            canonical: true,
            grants: const {'admin'},
            deferredPrefix: 'catalog_mfe',
            federationClass: 'CatalogPage',
            moduleUri: 'package:catalog_mfe/catalog_module.dart',
          ),
        ],
        rootGrants: const {'admin'},
      ),
    );

    expect(source, contains('class \$ShopHostJasprMicroApp'));
    expect(source, contains('JasprMicroApp('));
    expect(source, contains("import 'package:mfe_jaspr/mfe_jaspr.dart';"));
    expect(
      source,
      contains(
        "import 'package:catalog_mfe/catalog_module.dart' deferred as catalog_mfe;",
      ),
    );
    expect(source, contains('catalog_mfe.loadLibrary'));
    expect(source, contains('catalog_mfe.\$CatalogPageFederation(scope)'));
    expect(source, contains("NodeKey('', 'mount_0_catalog')"));
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('package:mfe_core')));
  });

  test('host emitter rejects a mount whose parent is not a host node', () {
    expect(
      () => emitJasprHostLibrary(
        HostProgram(
          className: 'ShopHost',
          libraryUri: 'package:host_shell/host.dart',
          hostNodes: const [
            PageNodeSpec(id: 'home', segments: [LiteralSegment('home')]),
          ],
          mounts: [
            HostMount(
              descriptorName: 'catalogDescriptor',
              descriptorImport:
                  'package:catalog_mfe/catalog_module.descriptor.g.dart',
              descriptor: const MfeGraphDescriptor(
                mfeId: 'catalog',
                moduleUri: 'package:catalog_mfe/catalog_module.dart',
                nodes: [PageNodeSpec(id: 'product', segments: [])],
              ),
              under: 'missing',
              addressId: 'catalog',
              canonical: false,
              grants: const {},
              deferredPrefix: 'catalog_mfe',
              federationClass: 'CatalogPage',
              moduleUri: 'package:catalog_mfe/catalog_module.dart',
            ),
          ],
        ),
      ),
      throwsA(isA<InvalidGenerationSourceError>()),
    );
  });

  test('federation emitter emits MfeJasprViewHost and delegates to sourceClassName', () {
    final source = const JasprFederationEmitter().emit(
      className: 'LaunchpadTasksModule',
      sourceClassName: 'LaunchpadTasksFeature',
      mfeId: 'launchpad_tasks',
      hasOnRegisterHook: true,
      onRegisterTakesScope: true,
      requires: const {'launchpad_tasks': '^0.1.0'},
      routes: const [
        MfeRouteSpec(
          methodName: 'tasksPage',
          isStatic: true,
          path: '/tasks',
          isViewController: true,
          parameters: [
            MfeParamSpec(
              name: 'viewContext',
              extractedName: 'viewContext',
              typeName: 'MfeViewContext',
              isContext: true,
            ),
          ],
        ),
      ],
    );

    expect(source, contains('LaunchpadTasksFeature.onRegister(bus, scope);'));
    expect(source, contains('MfeJasprViewHost('));
    expect(source, contains('params: params,'));
    expect(
      source,
      contains('controllerFactory: (viewContext) => LaunchpadTasksFeature.tasksPage(viewContext),'),
    );
    expect(source, isNot(contains('package:flutter')));
  });

  test('host emitter exposes registry and forwards grantController/initialLocation', () {
    final source = emitJasprHostLibrary(
      const HostProgram(
        className: 'LaunchpadHost',
        libraryUri: 'package:launchpad_jaspr/app.dart',
        hostNodes: [PageNodeSpec(id: 'home', segments: [])],
      ),
    );
    expect(source, contains("String initialLocation = '/',"));
    expect(
      source,
      contains('RuntimeCapabilityGrantController? grantController,'),
    );
    expect(
      source,
      contains(
        'CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),',
      ),
    );
    expect(
      source,
      contains('JasprFederationRegistry get registry => app.registry;'),
    );
  });
}
