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

  test(
    'new core nodes construct with defaults and traverse in findFacetdNodes',
    () {
      const link = FacetdLink(
        href: '/devotionals',
        testId: 'link-1',
        semanticsLabel: 'All devotionals',
        child: FacetdText('Browse'),
      );
      const chip = FacetdChip(
        label: 'Grace',
        selected: true,
        testId: 'chip-1',
        href: '/tags/grace',
      );
      const image = FacetdImage(
        src: 'https://example.com/hero.jpg',
        alt: 'Hero banner',
        aspectRatio: 16 / 9,
        testId: 'img-1',
      );
      const formNode = FacetdForm(
        action: '/search',
        method: FacetdFormMethod.get,
        testId: 'form-1',
        children: <FacetdNode>[
          FacetdTextField(fieldKey: 'q', label: 'Search'),
          FacetdButton(label: 'Go'),
        ],
      );
      const wrapNode = FacetdWrap(
        gap: FacetdSpacingRole.sm,
        runGap: FacetdSpacingRole.md,
        alignment: FacetdMainAxisAlignment.center,
        children: <FacetdNode>[chip],
      );
      const videoNode = FacetdVideo(
        src: 'https://example.com/clip.mp4',
        posterSrc: 'https://example.com/poster.jpg',
        title: 'Intro',
        aspectRatio: 16 / 9,
        testId: 'video-1',
        fallback: FacetdText('Video fallback'),
      );
      const audioNode = FacetdAudio(
        src: 'https://example.com/audio.mp3',
        title: 'Podcast',
        testId: 'audio-1',
        fallback: FacetdText('Audio fallback'),
      );

      const tree = FacetdColumn(
        children: <FacetdNode>[
          link,
          image,
          formNode,
          wrapNode,
          videoNode,
          audioNode,
        ],
      );

      expect(findFacetdNodes<FacetdLink>(tree).single.href, '/devotionals');
      expect(findFacetdNodes<FacetdChip>(tree).single.label, 'Grace');
      expect(
        findFacetdNodes<FacetdImage>(tree).single.fit,
        FacetdImageFit.cover,
      );
      expect(
        findFacetdNodes<FacetdForm>(tree).single.method,
        FacetdFormMethod.get,
      );
      expect(
        findFacetdNodes<FacetdWrap>(tree).single.gap,
        FacetdSpacingRole.sm,
      );
      expect(findFacetdNodes<FacetdVideo>(tree).single.controls, isTrue);
      expect(findFacetdNodes<FacetdAudio>(tree).single.autoplay, isFalse);
      expect(
        findFacetdNodes<FacetdText>(tree).map((n) => n.text),
        const <String>['Browse', 'Video fallback', 'Audio fallback'],
      );
      expect(findFacetdNodes<FacetdTextField>(tree).single.fieldKey, 'q');
      expect(findFacetdNodes<FacetdButton>(tree).single.label, 'Go');
    },
  );

  test('FacetdSegmentedControl, FacetdSelect, and FacetdSwitch support sealed unions, enums, guards, and tree queries', () {
    _ViewMode? lastMode;
    _SortOrder? lastSort;
    bool? lastEnabled;

    final segmented = FacetdSegmentedControl<_ViewMode>(
      options: const <FacetdOption<_ViewMode>>[
        FacetdOption(value: _GridMode(), label: 'Grid', icon: FacetdIcon.add),
        FacetdOption(value: _ListMode(), label: 'List'),
        FacetdOption(value: _BoardMode(), label: 'Board', enabled: false),
      ],
      selected: const _ListMode(),
      semanticsLabel: 'View mode',
      testId: 'seg-mode',
      onChanged: (v) => lastMode = v,
    );

    final selectNode = FacetdSelect<_SortOrder>(
      options: const <FacetdOption<_SortOrder>>[
        FacetdOption(value: _SortOrder.newest, label: 'Newest'),
        FacetdOption(value: _SortOrder.title, label: 'Title', enabled: false),
        FacetdOption(value: _SortOrder.popular, label: 'Popular'),
      ],
      selected: _SortOrder.newest,
      label: 'Sort by',
      placeholder: 'Choose sort',
      fieldKey: 'sort',
      testId: 'sel-sort',
      onChanged: (v) => lastSort = v,
    );

    final switchNode = FacetdSwitch(
      label: 'Live sync',
      value: true,
      fieldKey: 'live_sync',
      testId: 'sw-sync',
      onChanged: (v) => lastEnabled = v,
    );

    expect(segmented.isInteractive, isTrue);
    expect(segmented.selectedIndex, 1);
    segmented.selectIndex(0);
    expect(lastMode, isA<_GridMode>());

    // Disabled option & out-of-bounds guards
    lastMode = null;
    segmented.selectIndex(2);
    segmented.selectIndex(-1);
    segmented.selectIndex(3);
    expect(lastMode, isNull);

    final disabledSegmented = FacetdSegmentedControl<_ViewMode>(
      options: const <FacetdOption<_ViewMode>>[
        FacetdOption(value: _GridMode(), label: 'Grid'),
      ],
      enabled: false,
      onChanged: (v) => lastMode = v,
    );
    expect(disabledSegmented.isInteractive, isFalse);
    expect(disabledSegmented.selectedIndex, isNull);
    disabledSegmented.selectIndex(0);
    expect(lastMode, isNull);

    const readOnlySegmented = FacetdSegmentedControl<_ViewMode>(
      options: <FacetdOption<_ViewMode>>[
        FacetdOption(value: _GridMode(), label: 'Grid'),
      ],
      selected: _GridMode(),
    );
    expect(readOnlySegmented.isInteractive, isFalse);
    expect(readOnlySegmented.selectedIndex, 0);
    readOnlySegmented.selectIndex(0);

    expect(selectNode.isInteractive, isTrue);
    expect(selectNode.selectedIndex, 0);
    selectNode.selectIndex(2);
    expect(lastSort, _SortOrder.popular);

    lastSort = null;
    selectNode.selectIndex(1);
    selectNode.selectIndex(-1);
    selectNode.selectIndex(99);
    expect(lastSort, isNull);

    final disabledSelect = FacetdSelect<_SortOrder>(
      options: const <FacetdOption<_SortOrder>>[
        FacetdOption(value: _SortOrder.newest, label: 'Newest'),
      ],
      enabled: false,
      onChanged: (v) => lastSort = v,
    );
    expect(disabledSelect.isInteractive, isFalse);
    disabledSelect.selectIndex(0);
    expect(lastSort, isNull);

    switchNode.onChanged?.call(false);
    expect(lastEnabled, isFalse);

    final tree = FacetdColumn(
      children: <FacetdNode>[segmented, selectNode, switchNode],
    );
    expect(
      findFacetdNodes<FacetdSegmentedControl<dynamic>>(tree),
      hasLength(1),
    );
    expect(findFacetdNodes<FacetdSelect<dynamic>>(tree), hasLength(1));
    expect(findFacetdNodes<FacetdSwitch>(tree).single.testId, 'sw-sync');
  });
}

sealed class _ViewMode {
  const _ViewMode();
}

final class _GridMode extends _ViewMode {
  const _GridMode();
}

final class _ListMode extends _ViewMode {
  const _ListMode();
}

final class _BoardMode extends _ViewMode {
  const _BoardMode();
}

enum _SortOrder { newest, title, popular }
