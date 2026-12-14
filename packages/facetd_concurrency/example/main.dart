import 'dart:typed_data';

import 'package:facetd_concurrency/facetd_concurrency.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

final class ChecksumService extends HeadlessMicroModule {
  ChecksumService({required super.scope});

  @override
  String get moduleId => 'checksum_service';

  @override
  Future<void> onInitialize() async {}

  @override
  void registerOnBus(MicroContractBus bus) {}

  Future<String> digestAsync(Uint8List bytes) =>
      isolateManager.computeSha256Checksum(bytes);
}

Future<void> main() async {
  final bus = MicroContractBus();
  final scope = DefaultMicroScope(bus: bus);
  final service = ChecksumService(scope: scope);
  await service.onInitialize();

  final envelope = TransferableDataEnvelope.fromBytes(
    Uint8List.fromList(const <int>[1, 2, 3, 4]),
    metadata: const <String, String>{'source': 'example'},
  );
  final bytes = envelope.materializeBytes();
  final digest = IsolateManager.sha256HexSync(bytes);
  assert(digest.length == 64);

  await scope.dispose();
  bus.dispose();
}
