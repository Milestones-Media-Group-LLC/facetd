import 'package:build/build.dart';
import 'package:mfe_codegen/mfe_codegen.dart';
import 'package:test/test.dart';

void main() {
  group('mfe_codegen', () {
    test('mfeModuleBuilder creates PartBuilder with .mfe.g.dart extension', () {
      final builder = mfeModuleBuilder(BuilderOptions.empty);
      expect(builder, isNotNull);
      expect(builder.buildExtensions['.dart'], contains('.mfe.g.dart'));
    });

    test('mfeSandboxBuilder creates LibraryBuilder with .sandbox.g.dart extension', () {
      final builder = mfeSandboxBuilder(BuilderOptions.empty);
      expect(builder, isNotNull);
      expect(builder.buildExtensions['.dart'], contains('.sandbox.g.dart'));
    });

    test('MicroModuleGenerator instance is const constructible', () {
      const generator = MicroModuleGenerator();
      expect(generator, isNotNull);
    });

    test('MicroSandboxGenerator instance is const constructible', () {
      const generator = MicroSandboxGenerator();
      expect(generator, isNotNull);
    });
  });
}
