import 'dart:async';

import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:test/test.dart';

void main() {
  test('LaunchpadTasksFeature registers store, validates empty input, and adds tasks', () async {
    final bus = MicroContractBus();
    final root = DefaultMicroScope(bus: bus);
    final moduleScope = root.createChildScope();
    final routeScope = moduleScope.createChildScope();
    final counter = LaunchpadTaskCounter.attachToScope(root);

    addTearDown(() async {
      await routeScope.dispose();
      await moduleScope.dispose();
      await root.dispose();
      bus.dispose();
    });

    LaunchpadTasksFeature.onRegister(bus, moduleScope);

    final locations = <String>[];
    final nav = CallbackFacetdNavigator(
      onPush: (loc) async => locations.add(loc),
      onGo: (_) {},
      onPop: () => locations.add('pop'),
      canPop: () => true,
      currentLocation: () => '/tasks',
    );

    final homeController = LaunchpadHomeController(
      FacetdViewContext(scope: root, navigator: nav),
    )..init();
    expect(homeController.state, 0);
    expect(
      findFacetdNodes<FacetdText>(homeController.build(homeController.state))
          .map((t) => t.text),
      contains('Tasks added: 0'),
    );

    final tasksController = LaunchpadTasksFeature.tasksPage(
      FacetdViewContext(scope: routeScope, navigator: nav),
    ) as LaunchpadTasksController;
    tasksController.init();
    expect(tasksController.state.tasks, isEmpty);

    await tasksController.submit();
    expect(tasksController.state.errorText, 'Enter a task title.');
    expect(counter.value, 0);

    tasksController.setDraft('Verify parity');
    await tasksController.submit();
    await Future<void>.delayed(Duration.zero);

    expect(tasksController.state.errorText, isNull);
    expect(tasksController.state.draft, '');
    expect(tasksController.state.tasks, ['Verify parity']);
    expect(counter.value, 1);
    expect(homeController.state, 1);

    tasksController.dispose();
    homeController.dispose();
  });
}
