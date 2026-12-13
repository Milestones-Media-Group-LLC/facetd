import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/facetd_descriptor_generator.dart';
import 'src/facetd_host_generator.dart';
import 'src/facetd_module_generator.dart';
import 'src/facetd_sandbox_generator.dart';

export 'src/facetd_descriptor_emitter.dart';
export 'src/facetd_descriptor_generator.dart';
export 'src/facetd_federation_emitter.dart';
export 'src/facetd_host_emitter.dart';
export 'src/facetd_host_generator.dart';
export 'src/facetd_module_generator.dart';
export 'src/facetd_module_reader.dart';
export 'src/facetd_sandbox_generator.dart';

Builder facetdModuleBuilder(BuilderOptions options) =>
    PartBuilder([const MicroModuleGenerator()], '.mfe.g.dart');

Builder facetdSandboxBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroSandboxGenerator(),
  generatedExtension: '.sandbox.g.dart',
);

Builder facetdDescriptorBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroDescriptorGenerator(),
  generatedExtension: '.descriptor.g.dart',
);

Builder facetdHostBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroHostGenerator(),
  generatedExtension: '.host.g.dart',
);
