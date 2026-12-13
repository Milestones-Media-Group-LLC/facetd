import 'package:test/test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

class MockResult implements MicroResult {
  final String value;
  const MockResult(this.value);
}

void main() {
  group('MicroResolution Pattern Matching', () {
    test('exhaustively matches MicroCompleted', () {
      const MicroResolution<MockResult> resolution = MicroCompleted<MockResult>(
        MockResult('success'),
      );

      final outcome = switch (resolution) {
        MicroCompleted(:final result) => 'completed: ${result.value}',
        MicroCancelled(:final reason) => 'cancelled: $reason',
        MicroFaulted(:final error) => 'faulted: $error',
      };

      expect(outcome, 'completed: success');
    });

    test('exhaustively matches MicroCancelled', () {
      const MicroResolution<MockResult> resolution = MicroCancelled(
        'user closed',
      );

      final outcome = switch (resolution) {
        MicroCompleted(:final result) => 'completed: ${result.value}',
        MicroCancelled(:final reason) => 'cancelled: $reason',
        MicroFaulted(:final error) => 'faulted: $error',
      };

      expect(outcome, 'cancelled: user closed');
    });

    test('exhaustively matches MicroFaulted', () {
      final exception = Exception('network failure');
      final MicroResolution<MockResult> resolution = MicroFaulted(exception);

      final outcome = switch (resolution) {
        MicroCompleted(:final result) => 'completed: ${result.value}',
        MicroCancelled(:final reason) => 'cancelled: $reason',
        MicroFaulted(:final error) => 'faulted: $error',
      };

      expect(outcome, 'faulted: Exception: network failure');
    });
  });
}
