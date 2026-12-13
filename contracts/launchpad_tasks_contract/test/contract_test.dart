import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_contract/tasks_graph.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:test/test.dart';

void main() {
  test('event snapshots are immutable and independent from caller data', () {
    final source = <String>['First'];
    final event = TaskAdded(source);
    source.add('Second');
    expect(event.tasks, ['First']);
    expect(() => event.tasks.add('Third'), throwsUnsupportedError);
  });

  test('the shared graph resolves the public task route', () {
    final matchResult = match([
      launchpadTasksGraph,
    ], Uri.parse(LaunchpadRoutes.tasks));
    expect(matchResult, isA<MatchedChain>());
    expect(
      (matchResult as MatchedChain).frames.single.nodeId,
      LaunchpadTasksAddress.nodeId,
    );
  });
}
