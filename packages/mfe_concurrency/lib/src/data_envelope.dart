import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;

/// A zero-copy data envelope utilizing [TransferableTypedData] to pass binary
/// and structured payloads between Dart isolates without expensive deep-memory copies,
/// with automatic web platform compatibility.
class TransferableDataEnvelope {
  final TransferableTypedData? _transferable;
  final Uint8List? _webBytes;
  final String contentType;
  final Map<String, String> metadata;

  TransferableDataEnvelope._({
    TransferableTypedData? transferable,
    Uint8List? webBytes,
    required this.contentType,
    required this.metadata,
  })  : _transferable = transferable,
        _webBytes = webBytes;

  /// Creates a [TransferableDataEnvelope] from raw byte data.
  factory TransferableDataEnvelope.fromBytes(
    Uint8List bytes, {
    String contentType = 'application/octet-stream',
    Map<String, String> metadata = const {},
  }) {
    if (kIsWeb) {
      return TransferableDataEnvelope._(
        webBytes: bytes,
        contentType: contentType,
        metadata: Map.unmodifiable(metadata),
      );
    }
    return TransferableDataEnvelope._(
      transferable: TransferableTypedData.fromList([bytes]),
      contentType: contentType,
      metadata: Map.unmodifiable(metadata),
    );
  }

  /// Creates a [TransferableDataEnvelope] by JSON-encoding a structured map.
  factory TransferableDataEnvelope.fromMap(
    Map<String, dynamic> data, {
    Map<String, String> metadata = const {},
  }) {
    final jsonString = jsonEncode(data);
    final bytes = Uint8List.fromList(utf8.encode(jsonString));
    return TransferableDataEnvelope.fromBytes(
      bytes,
      contentType: 'application/json',
      metadata: metadata,
    );
  }

  /// Creates a [TransferableDataEnvelope] from a plain UTF-8 string.
  factory TransferableDataEnvelope.fromString(
    String text, {
    String contentType = 'text/plain',
    Map<String, String> metadata = const {},
  }) {
    final bytes = Uint8List.fromList(utf8.encode(text));
    return TransferableDataEnvelope.fromBytes(
      bytes,
      contentType: contentType,
      metadata: metadata,
    );
  }

  /// Materializes the underlying data into a contiguous [Uint8List].
  ///
  /// Note: Once materialized on native platforms, the underlying [TransferableTypedData] is consumed.
  Uint8List materializeBytes() {
    if (kIsWeb || _transferable == null) {
      return _webBytes ?? Uint8List(0);
    }
    final byteBuffer = _transferable.materialize();
    return byteBuffer.asUint8List();
  }

  /// Materializes and decodes the envelope as a UTF-8 string.
  String materializeString() {
    final bytes = materializeBytes();
    return utf8.decode(bytes);
  }

  /// Materializes and decodes the envelope as a JSON map.
  Map<String, dynamic> materializeJson() {
    final jsonString = materializeString();
    final decoded = jsonDecode(jsonString);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw FormatException('Expected JSON Map but decoded ${decoded.runtimeType}');
  }
}
