import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_test/facetd_test.dart';
import 'package:flutter_test/flutter_test.dart';

final class CounterIncremented implements MicroEvent {
  const CounterIncremented(this.value);
  final int value;
}

void main() {
  test('records emitted events and captures faults with TestMicroScope', () {
    final bus = MockMicroContractBus();
    final scope = TestMicroScope(bus: bus);

    bus.fireEvent(const CounterIncremented(1));
    expect(bus.eventsOf<CounterIncremented>(), hasLength(1));
    expect(scope.faultReporter.reports, isEmpty);

    scope.dispose();
    bus.dispose();
  });
}
