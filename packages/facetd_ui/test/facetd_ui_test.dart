import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:test/test.dart';

final class _CounterController extends FacetdViewController<int> {
  _CounterController(FacetdViewContext context) : super(context, 0);

  bool initialized = false;
  bool cleanedUp = false;

  @override
  void init() {
    initialized = true;
    onDispose(() {
      cleanedUp = true;
    });
  }

  void increment() => emit(state + 1);

  @override
  FacetdNode build(int state) {
    return FacetdScaffold(
      title: 'Counter',
      actions: const <FacetdNode>[FacetdBadge(label: 'Beta')],
      body: FacetdCenteredContainer(
        child: FacetdCard(
          child: FacetdColumn(
            gap: FacetdSpacingRole.md,
            children: <FacetdNode>[
              FacetdText('Count: $state', testId: 'count'),
              FacetdRow(
                gap: FacetdSpacingRole.sm,
                children: <FacetdNode>[
                  FacetdButton(label: 'Add', onPressed: increment),
                  const FacetdSpacer(),
                ],
              ),
              const FacetdDivider(),
              const FacetdTextField(fieldKey: 'note', label: 'Note'),
              const FacetdListTile(
                title: 'Item',
                trailing: FacetdCustomSlot(
                  slotId: 'trailing-slot',
                  fallback: FacetdText('Fallback'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  test(
    'controller emits updates, runs disposers, and ignores post-dispose',
    () {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      final nav = CallbackFacetdNavigator(
        onPush: (_) async {},
        onGo: (_) {},
        onPop: () {},
        canPop: () => false,
        currentLocation: () => '/',
      );
      final controller = _CounterController(
        FacetdViewContext(scope: scope, navigator: nav),
      );

      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.init();
      expect(controller.initialized, isTrue);

      controller.increment();
      expect(controller.state, 1);
      expect(notifications, 1);

      final tree = controller.build(controller.state);
      expect(findFacetdNodes<FacetdText>(tree).map((n) => n.text), [
        'Count: 1',
        'Fallback',
      ]);
      expect(findFacetdNodes<FacetdButton>(tree).single.label, 'Add');
      expect(
        findFacetdNodes<FacetdCustomSlot>(tree).single.slotId,
        'trailing-slot',
      );

      controller.dispose();
      expect(controller.isDisposed, isTrue);
      expect(controller.cleanedUp, isTrue);

      controller.increment();
      expect(controller.state, 1);
      expect(notifications, 1);

      scope.dispose();
      bus.dispose();
    },
  );
}
