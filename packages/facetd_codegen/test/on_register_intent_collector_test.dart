import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:facetd_codegen/src/facetd_module_reader.dart';
import 'package:test/test.dart';

String? _resolveDartSdkPath() {
  final exe = File(Platform.resolvedExecutable);
  final binDir = exe.parent;
  // When invoked via `dart test`, `<dart-sdk>/bin/dart` already has `../version`.
  if (File('${binDir.parent.path}/version').existsSync()) {
    return binDir.parent.path;
  }
  // When invoked via `flutter test`, `flutter_tester` lives under
  // `<flutter>/bin/cache/artifacts/engine/<platform>/flutter_tester`.
  var dir = binDir;
  for (var i = 0; i < 6; i++) {
    final candidate = '${dir.path}/dart-sdk';
    if (File('$candidate/version').existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}

Future<List<String>> _collectIntentNames(String source) async {
  final dir = Directory.systemTemp.createTempSync('facetd_intent_collector_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  final filePath = '${dir.path}/module.dart';
  File(filePath).writeAsStringSync(source);

  final collection = AnalysisContextCollection(
    includedPaths: [dir.path],
    sdkPath: _resolveDartSdkPath(),
  );
  try {
    final context = collection.contextFor(filePath);
    final result = await context.currentSession.getResolvedLibrary(filePath);
    expect(result, isA<ResolvedLibraryResult>());
    final types = collectOwnedIntentTypes(
      result as ResolvedLibraryResult,
      'SampleModule',
    );
    return types.map((t) => t.element.name!).toList();
  } finally {
    await collection.dispose();
  }
}

void main() {
  group('collectOwnedIntentTypes', () {
    test(
      'collects inline, same-class static, top-level, and cyclic helper intents while ignoring uncalled helpers',
      () async {
        final names = await _collectIntentNames('''
class StubBus {
  void registerIntentHandler<I, R>(void Function(I) handler) {}
}

class StubResult {}
class InlineIntent {}
class StaticHelperIntent {}
class TopLevelIntent {}
class CyclicIntent {}
class UncalledIntent {}

void _registerTopLevel(StubBus bus) {
  bus.registerIntentHandler<TopLevelIntent, StubResult>((_) {});
}

void _cycleA(StubBus bus) {
  _cycleB(bus);
}

void _cycleB(StubBus bus) {
  bus.registerIntentHandler<CyclicIntent, StubResult>((_) {});
  _cycleA(bus);
}

void _unusedHelper(StubBus bus) {
  bus.registerIntentHandler<UncalledIntent, StubResult>((_) {});
}

class SampleModule {
  static void onRegister(StubBus bus) {
    bus.registerIntentHandler<InlineIntent, StubResult>((_) {});
    _registerStatic(bus);
    _registerTopLevel(bus);
    _cycleA(bus);
  }

  static void _registerStatic(StubBus bus) {
    bus.registerIntentHandler<StaticHelperIntent, StubResult>((_) {});
  }
}
''');

        expect(
          names,
          unorderedEquals([
            'InlineIntent',
            'StaticHelperIntent',
            'TopLevelIntent',
            'CyclicIntent',
          ]),
        );
        expect(names, isNot(contains('UncalledIntent')));
      },
    );
  });
}
