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

  /// Cache of the materialized payload. On native platforms
  /// [TransferableTypedData.materialize] consumes the underlying memory and
  /// may only be invoked once, so every subsequent read is served from here.
  Uint8List? _materialized;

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

  /// Whether the payload has already been materialized into this isolate.
  ///
  /// Once `true` on native platforms, the envelope can no longer be sent
  /// zero-copy to another isolate; the bytes live in [materializeBytes].
  bool get isMaterialized => _materialized != null || _transferable == null;

  /// Materializes the underlying data into a contiguous [Uint8List].
  ///
  /// Safe to call repeatedly: the first call on native platforms consumes the
  /// [TransferableTypedData]; the result is cached and returned on every
  /// subsequent call ([materializeString] and [materializeJson] rely on this).
  Uint8List materializeBytes() {
    final cached = _materialized;
    if (cached != null) return cached;

    final transferable = _transferable;
    final Uint8List bytes;
    if (kIsWeb || transferable == null) {
      bytes = _webBytes ?? Uint8List(0);
    } else {
      bytes = transferable.materialize().asUint8List();
    }
    _materialized = bytes;
    return bytes;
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
