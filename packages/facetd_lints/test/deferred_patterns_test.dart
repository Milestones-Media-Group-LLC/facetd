import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

void main() {
  group('Config-driven INV-07 deferred package discovery', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_inv07_patterns_');
    });

    tearDown(() => root.deleteSync(recursive: true));

    void writeBrownfieldWorkspace({bool eagerImport = true}) {
      Directory('${root.path}/packages/mfe_control_center/lib/src')
          .createSync(recursive: true);
      File('${root.path}/packages/mfe_control_center/lib/src/internal.dart')
          .writeAsStringSync('class InternalHelper {}\n');
      File(
        '${root.path}/packages/mfe_control_center/lib/mfe_control_center.dart',
      ).writeAsStringSync('''
import 'package:mfe_control_center/src/internal.dart';

class ControlCenterWidget {
  final InternalHelper helper = InternalHelper();
}
''');

      Directory('${root.path}/apps/rivet_app/lib').createSync(recursive: true);
      File('${root.path}/apps/rivet_app/lib/workstation.dart')
          .writeAsStringSync(
            eagerImport
                ? '''
import 'package:mfe_control_center/mfe_control_center.dart';

void mount() {
  ControlCenterWidget();
}
'''
                : '''
import 'package:mfe_control_center/mfe_control_center.dart'
    deferred as control_center;

Future<void> mount() async {
  await control_center.loadLibrary();
}
''',
          );
    }

    test('flags eager import of configured mfe_* packages with INV-07-NON-DEFERRED-IMPORT without descriptors', () {
      writeBrownfieldWorkspace(eagerImport: true);

      // Without configured patterns or descriptors, INV-07 does not flag mfe_*.
      final unconfigured = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
      );
      expect(unconfigured.isClean, isTrue);

      // With deferredPackagePatterns, eager import is flagged while intra-package import is allowed.
      final configured = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
        deferredPackagePatterns: const ['mfe_*'],
      );
      expect(configured.isClean, isFalse);
      expect(configured.countsByRule['INV-07'], 1);
      expect(configured.files, hasLength(1));
      expect(
        configured.files.single.path,
        'apps/rivet_app/lib/workstation.dart',
      );
      expect(
        configured.files.single.violations.single.effectiveSubCode,
        'INV-07-NON-DEFERRED-IMPORT',
      );
    });

    test('reads deferred_packages from facetd.yaml automatically', () {
      writeBrownfieldWorkspace(eagerImport: true);
      File('${root.path}/facetd.yaml').writeAsStringSync('''
# Brownfield Rivet layout
deferred_packages:
  - mfe_*
''');

      final report = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
      );
      expect(report.isClean, isFalse);
      expect(report.countsByRule['INV-07'], 1);
      expect(
        report.files.single.violations.single.effectiveSubCode,
        'INV-07-NON-DEFERRED-IMPORT',
      );
    });

    test('passes when configured mfe_* package is imported deferred as', () {
      writeBrownfieldWorkspace(eagerImport: false);
      File('${root.path}/facetd.yaml')
          .writeAsStringSync('deferred_packages: [packages/mfe_*]\n');

      final report = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
      );
      expect(report.isClean, isTrue);
    });
  });
}
