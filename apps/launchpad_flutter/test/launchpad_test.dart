import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:launchpad_flutter/main.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_contract/tasks_graph.dart';
import 'package:launchpad_tasks_flutter_mfe/tasks_module.descriptor.g.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

void main() {
  setUpAll(warmUpLaunchpad);

  test('generated descriptor agrees with the shared contract graph', () {
    const generated = launchpad_tasksDescriptor;
    expect(generated.mfeId, launchpadTasksGraph.mfeId);
    expect(generated.requires, launchpadTasksGraph.requires);
    expect(generated.intents, launchpadTasksGraph.intents);
    final actual = generated.nodes.single as PageNodeSpec;
    final expected = launchpadTasksGraph.nodes.single as PageNodeSpec;
    expect(actual.id, 'tasks');
    expect(actual.segments, expected.segments);
    expect(actual.transition, expected.transition);
    expect(actual.requiredCaps, expected.requiredCaps);
  });

  testWidgets(
    'host loads task feature, receives event, retains data on remount',
    (tester) async {
      final session = LaunchpadSession();
      addTearDown(session.dispose);
      await tester.pumpWidget(LaunchpadApp(session: session));
      await tester.pumpAndSettle();
      expect(find.text('Tasks added: 0'), findsOneWidget);
      expect(session.app.registry.isLoaded('launchpad_tasks'), isFalse);

      await tester.tap(find.text('Open tasks'));
      await tester.pumpAndSettle();
      expect(session.app.registry.isLoaded('launchpad_tasks'), isTrue);
      expect(session.app.registry.registerOnBusCount('launchpad_tasks'), 1);
      expect(find.text('No tasks yet.'), findsOneWidget);

      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a task title.'), findsOneWidget);
      expect(session.taskCount.value, 0);

      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Review build',
      );
      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();
      expect(find.text('Review build'), findsOneWidget);
      expect(session.taskCount.value, 1);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Tasks added: 1'), findsOneWidget);
      await tester.tap(find.text('Open tasks'));
      await tester.pumpAndSettle();
      expect(find.text('Review build'), findsOneWidget);
      expect(session.app.registry.registerOnBusCount('launchpad_tasks'), 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('two hosts do not share task state or intent registrations', () async {
    final first = LaunchpadSession();
    final second = LaunchpadSession();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final result = await first.app.registry.dispatch<AddTaskIntent, TaskResult>(
      const AddTaskIntent('First session'),
    );
    expect(result, isA<MicroCompleted<TaskResult>>());
    await Future<void>.delayed(Duration.zero);
    expect(first.taskCount.value, 1);
    expect(second.taskCount.value, 0);
    expect(second.app.registry.isLoaded('launchpad_tasks'), isFalse);
  });
}
