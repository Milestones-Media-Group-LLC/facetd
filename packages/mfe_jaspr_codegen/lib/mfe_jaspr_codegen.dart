import 'package:build/build.dart';
import 'package:mfe_codegen/mfe_codegen.dart';
import 'package:source_gen/source_gen.dart';

import 'src/jaspr_host_generator.dart';
import 'src/jaspr_module_generator.dart';

export 'src/jaspr_federation_emitter.dart';
export 'src/jaspr_host_emitter.dart';
export 'src/jaspr_host_generator.dart';
export 'src/jaspr_module_generator.dart';

Builder mfeJasprModuleBuilder(BuilderOptions options) =>
    PartBuilder([const JasprMicroModuleGenerator()], '.jaspr.g.dart');

Builder mfeJasprDescriptorBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroDescriptorGenerator(),
  generatedExtension: '.descriptor.g.dart',
);

Builder mfeJasprHostBuilder(BuilderOptions options) => LibraryBuilder(
  const JasprMicroHostGenerator(),
  generatedExtension: '.jaspr_host.g.dart',
);
