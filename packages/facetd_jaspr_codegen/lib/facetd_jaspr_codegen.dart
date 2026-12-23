import 'package:build/build.dart';
import 'package:facetd_codegen_core/facetd_codegen_core.dart';
import 'package:source_gen/source_gen.dart';

import 'src/jaspr_host_generator.dart';
import 'src/jaspr_module_generator.dart';

export 'src/jaspr_federation_emitter.dart';
export 'src/jaspr_host_emitter.dart';
export 'src/jaspr_host_generator.dart';
export 'src/jaspr_module_generator.dart';

Builder facetdJasprModuleBuilder(BuilderOptions options) =>
    PartBuilder([const JasprMicroModuleGenerator()], '.jaspr.g.dart');

Builder facetdJasprDescriptorBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroDescriptorGenerator(),
  generatedExtension: '.descriptor.g.dart',
);

Builder facetdJasprHostBuilder(BuilderOptions options) => LibraryBuilder(
  const JasprMicroHostGenerator(),
  generatedExtension: '.jaspr_host.g.dart',
);
