import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:launchpad_jaspr/launchpad_jaspr_app.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_contract/tasks_graph.dart';
import 'package:launchpad_tasks_jaspr_mfe/tasks_module.descriptor.g.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_ui_jaspr/mfe_ui_jaspr.dart';

void main() {
  setUpAll(warmUpLaunchpadJaspr);

  testComponents(
    'host loads task feature, receives event, and retains data across remount',
    (tester) async {
      final session = LaunchpadJasprSession();
      addTearDown(session.dispose);

      tester.pumpComponent(LaunchpadJasprApp(session: session));
      await Future<void>.delayed(Duration.zero);
      await tester.pump();

      expect(find.text('Tasks added: 0'), findsOneComponent);
      expect(session.app.registry.isLoaded('launchpad_tasks'), isFalse);

      await tester.click(
        find.ancestor(
          of: find.text('Open tasks'),
          matching: find.tag('button'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();

      expect(session.app.registry.isLoaded('launchpad_tasks'), isTrue);
      expect(session.app.registry.registerOnBusCount('launchpad_tasks'), 1);
      expect(find.text('No tasks yet.'), findsOneComponent);

      await tester.click(
        find.ancestor(of: find.text('Add task'), matching: find.tag('button')),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();

      expect(find.text('Enter a task title.'), findsOneComponent);
      expect(session.taskCount.value, 0);

      final titleInput = find
          .byKey(const ValueKey<String>('field:task-title'))
          .evaluate()
          .single;
      (titleInput.component as input<String>).onInput?.call('Review build');
      await tester.pump();

      await tester.click(
        find.ancestor(of: find.text('Add task'), matching: find.tag('button')),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();

      expect(find.text('Enter a task title.'), findsNothing);
      expect(find.text('Review build'), findsOneComponent);
      expect(session.taskCount.value, 1);

      await tester.click(
        find.byElementPredicate(
          (element) =>
              element.component is button &&
              (element.component as button).classes?.contains(
                    'mfe-app-bar-back',
                  ) ==
                  true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();

      expect(find.text('Tasks added: 1'), findsOneComponent);

      await tester.click(
        find.ancestor(
          of: find.text('Open tasks'),
          matching: find.tag('button'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();

      expect(find.text('Review build'), findsOneComponent);
      expect(session.app.registry.registerOnBusCount('launchpad_tasks'), 1);
    },
  );

  test('two hosts do not share task state or intent registrations', () async {
    final first = LaunchpadJasprSession();
    final second = LaunchpadJasprSession();
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    final result = await first.bus.dispatch<AddTaskIntent, TaskResult>(
      const AddTaskIntent('First session'),
    );
    expect(result, isA<MicroCompleted<TaskResult>>());
    await Future<void>.delayed(Duration.zero);

    expect(first.taskCount.value, 1);
    expect(second.taskCount.value, 0);
    expect(second.app.registry.isLoaded('launchpad_tasks'), isFalse);
  });

  test(
    'generated Jaspr descriptor and DTCG stylesheet match Flutter target semantics',
    () {
      expect(launchpad_tasksDescriptor.mfeId, launchpadTasksGraph.mfeId);
      expect(
        launchpad_tasksDescriptor.moduleUri,
        'package:launchpad_tasks_jaspr_mfe/tasks_module.dart',
      );
      expect(launchpad_tasksDescriptor.requires, launchpadTasksGraph.requires);
      expect(launchpad_tasksDescriptor.intents, launchpadTasksGraph.intents);
      final actual = launchpad_tasksDescriptor.nodes.single as PageNodeSpec;
      final expected = launchpadTasksGraph.nodes.single as PageNodeSpec;
      expect(actual.id, 'tasks');
      expect(actual.segments, expected.segments);
      expect(actual.transition, expected.transition);
      expect(actual.requiredCaps, expected.requiredCaps);

      final css = mfeUiStylesheet();
      expect(css, contains('--mfe-surface-primary: #2196f3'));
      expect(css, contains('.mfe-scaffold'));
      expect(css, contains('.mfe-app-bar'));
      expect(css, contains('.mfe-card'));
    },
  );
}
