import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';
import 'src/mfe_descriptor_generator.dart';
import 'src/mfe_host_generator.dart';
import 'src/mfe_module_generator.dart';
import 'src/mfe_sandbox_generator.dart';

export 'src/mfe_descriptor_emitter.dart';
export 'src/mfe_descriptor_generator.dart';
export 'src/mfe_federation_emitter.dart';
export 'src/mfe_host_emitter.dart';
export 'src/mfe_host_generator.dart';
export 'src/mfe_module_generator.dart';
export 'src/mfe_module_reader.dart';
export 'src/mfe_sandbox_generator.dart';

Builder mfeModuleBuilder(BuilderOptions options) =>
    PartBuilder([const MicroModuleGenerator()], '.mfe.g.dart');

Builder mfeSandboxBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroSandboxGenerator(),
  generatedExtension: '.sandbox.g.dart',
);

Builder mfeDescriptorBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroDescriptorGenerator(),
  generatedExtension: '.descriptor.g.dart',
);

Builder mfeHostBuilder(BuilderOptions options) => LibraryBuilder(
  const MicroHostGenerator(),
  generatedExtension: '.host.g.dart',
);
