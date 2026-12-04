import 'package:mfe_runtime/mfe_runtime.dart';
import 'package:mfe_ui/mfe_ui.dart';
import 'package:test/test.dart';

final class _CounterController extends MfeViewController<int> {
  _CounterController(MfeViewContext context) : super(context, 0);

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
  MfeNode build(int state) {
    return MfeScaffold(
      title: 'Counter',
      actions: const <MfeNode>[
        MfeBadge(label: 'Beta'),
      ],
      body: MfeCenteredContainer(
        child: MfeCard(
          child: MfeColumn(
            gap: MfeSpacingRole.md,
            children: <MfeNode>[
              MfeText('Count: $state', testId: 'count'),
              MfeRow(
                gap: MfeSpacingRole.sm,
                children: <MfeNode>[
                  MfeButton(label: 'Add', onPressed: increment),
                  const MfeSpacer(),
                ],
              ),
              const MfeDivider(),
              const MfeTextField(fieldKey: 'note', label: 'Note'),
              const MfeListTile(
                title: 'Item',
                trailing: MfeCustomSlot(
                  slotId: 'trailing-slot',
                  fallback: MfeText('Fallback'),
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
  test('controller emits updates, runs disposers, and ignores post-dispose', () {
    final bus = MicroContractBus();
    final scope = DefaultMicroScope(bus: bus);
    final nav = CallbackMfeNavigator(
      onPush: (_) async {},
      onGo: (_) {},
      onPop: () {},
      canPop: () => false,
      currentLocation: () => '/',
    );
    final controller = _CounterController(
      MfeViewContext(scope: scope, navigator: nav),
    );

    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.init();
    expect(controller.initialized, isTrue);

    controller.increment();
    expect(controller.state, 1);
    expect(notifications, 1);

    final tree = controller.build(controller.state);
    expect(findMfeNodes<MfeText>(tree).map((n) => n.text), [
      'Count: 1',
      'Fallback',
    ]);
    expect(findMfeNodes<MfeButton>(tree).single.label, 'Add');
    expect(findMfeNodes<MfeCustomSlot>(tree).single.slotId, 'trailing-slot');

    controller.dispose();
    expect(controller.isDisposed, isTrue);
    expect(controller.cleanedUp, isTrue);

    controller.increment();
    expect(controller.state, 1);
    expect(notifications, 1);

    scope.dispose();
    bus.dispose();
  });
}
