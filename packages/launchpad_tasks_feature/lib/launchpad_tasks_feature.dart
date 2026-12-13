import 'dart:async';

import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:facetd_ui/facetd_ui.dart';

/// Session-scoped task store registered on the tasks module scope.
final class LaunchpadTaskStore {
  final List<String> _tasks = <String>[];

  List<String> get snapshot => List<String>.unmodifiable(_tasks);

  Future<MicroResolution<TaskResult>> add(
    AddTaskIntent intent,
    MicroContractBus bus,
  ) async {
    final title = intent.title.trim();
    if (title.isEmpty) {
      return const MicroCancelled<TaskResult>('Enter a task title.');
    }
    _tasks.add(title);
    bus.fireEvent(TaskAdded(snapshot));
    return MicroCompleted<TaskResult>(TaskAddedResult(_tasks.length));
  }
}

/// Root-scope reactive counter tracking total tasks added in a session across
/// route mounts and unmounts.
final class LaunchpadTaskCounter extends RuntimeValue<int> {
  LaunchpadTaskCounter([super.initial = 0]);

  /// Attaches a session counter to [rootScope] listening to [TaskAdded] events
  /// and cancels the subscription when [rootScope] disposes.
  static LaunchpadTaskCounter attachToScope(MicroScope rootScope) {
    final counter = LaunchpadTaskCounter();
    rootScope.registerSingleton<LaunchpadTaskCounter>(counter);
    final subscription = rootScope.bus.on<TaskAdded>().listen((event) {
      counter.value = event.tasks.length;
    });
    rootScope.onDispose(subscription.cancel);
    return counter;
  }
}

/// Controller for the Launchpad host landing page rendered across Flutter and
/// Jaspr targets from one pure-Dart definition.
final class LaunchpadHomeController extends FacetdViewController<int> {
  LaunchpadHomeController(FacetdViewContext context)
    : super(
        context,
        context.scope.maybeGet<LaunchpadTaskCounter>()?.value ?? 0,
      );

  LaunchpadTaskCounter? _counter;
  StreamSubscription<TaskAdded>? _subscription;

  void _onCounterChanged() {
    final counter = _counter;
    if (counter != null) {
      emit(counter.value);
    }
  }

  @override
  void init() {
    final counter = context.scope.maybeGet<LaunchpadTaskCounter>();
    if (counter != null) {
      _counter = counter;
      emit(counter.value);
      counter.addListener(_onCounterChanged);
      onDispose(() => counter.removeListener(_onCounterChanged));
      return;
    }
    _subscription = context.scope.bus.on<TaskAdded>().listen((event) {
      emit(event.tasks.length);
    });
    onDispose(() {
      final sub = _subscription;
      if (sub != null) unawaited(sub.cancel());
    });
  }

  @override
  FacetdNode build(int state) {
    return FacetdScaffold(
      title: 'Launchpad',
      body: FacetdCenteredContainer(
        padding: FacetdSpacingRole.lg,
        child: FacetdCard(
          child: FacetdColumn(
            gap: FacetdSpacingRole.md,
            shrinkWrap: true,
            crossAxisAlignment: FacetdCrossAxisAlignment.start,
            children: <FacetdNode>[
              const FacetdText(
                'Your workspace',
                typography: FacetdTypographyRole.headingLg,
              ),
              FacetdText(
                'Tasks added: $state',
                typography: FacetdTypographyRole.bodyMd,
              ),
              FacetdButton(
                label: 'Open tasks',
                icon: FacetdIcon.taskAlt,
                onPressed: () =>
                    unawaited(navigator.push(LaunchpadRoutes.tasks)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const Object _unset = Object();

/// Immutable view state for [LaunchpadTasksController].
final class LaunchpadTasksState {
  final List<String> tasks;
  final String draft;
  final String? errorText;
  final bool submitting;

  const LaunchpadTasksState({
    this.tasks = const <String>[],
    this.draft = '',
    this.errorText,
    this.submitting = false,
  });

  LaunchpadTasksState copyWith({
    List<String>? tasks,
    String? draft,
    Object? errorText = _unset,
    bool? submitting,
  }) {
    return LaunchpadTasksState(
      tasks: tasks ?? this.tasks,
      draft: draft ?? this.draft,
      errorText: identical(errorText, _unset)
          ? this.errorText
          : errorText as String?,
      submitting: submitting ?? this.submitting,
    );
  }
}

/// Controller driving the Launchpad tasks page in both Flutter and Jaspr MFEs.
final class LaunchpadTasksController
    extends FacetdViewController<LaunchpadTasksState> {
  LaunchpadTasksController(FacetdViewContext context)
    : super(
        context,
        LaunchpadTasksState(
          tasks:
              context.scope.maybeGet<LaunchpadTaskStore>()?.snapshot ??
              const <String>[],
        ),
      );

  StreamSubscription<TaskAdded>? _subscription;

  @override
  void init() {
    final initial =
        context.scope.maybeGet<LaunchpadTaskStore>()?.snapshot ??
        const <String>[];
    if (initial.isNotEmpty) {
      emit(state.copyWith(tasks: initial));
    }
    _subscription = context.scope.bus.on<TaskAdded>().listen((event) {
      emit(state.copyWith(tasks: event.tasks));
    });
    onDispose(() {
      final sub = _subscription;
      if (sub != null) unawaited(sub.cancel());
    });
  }

  void setDraft(String next) {
    emit(state.copyWith(draft: next, errorText: null));
  }

  Future<void> submit() async {
    if (state.submitting) return;
    final title = state.draft;
    emit(state.copyWith(submitting: true, errorText: null));
    try {
      final result = await context.scope.bus
          .dispatch<AddTaskIntent, TaskResult>(AddTaskIntent(title));
      if (isDisposed) return;
      final updated =
          context.scope.maybeGet<LaunchpadTaskStore>()?.snapshot ?? state.tasks;
      switch (result) {
        case MicroCompleted<TaskResult>():
          emit(
            state.copyWith(
              tasks: updated,
              draft: '',
              errorText: null,
              submitting: false,
            ),
          );
        case MicroCancelled<TaskResult>(:final reason):
          emit(
            state.copyWith(
              errorText: reason ?? 'Cancelled.',
              submitting: false,
            ),
          );
        case MicroFaulted<TaskResult>():
          emit(
            state.copyWith(
              errorText: 'Task could not be added. Try again.',
              submitting: false,
            ),
          );
      }
    } catch (_) {
      if (!isDisposed) {
        emit(
          state.copyWith(
            errorText: 'Task could not be added. Try again.',
            submitting: false,
          ),
        );
      }
    }
  }

  @override
  FacetdNode build(LaunchpadTasksState state) {
    return FacetdScaffold(
      title: 'Tasks',
      showBackButton: true,
      onBack: navigator.pop,
      body: FacetdCenteredContainer(
        padding: FacetdSpacingRole.lg,
        child: FacetdColumn(
          gap: FacetdSpacingRole.md,
          scrollable: true,
          children: <FacetdNode>[
            FacetdCard(
              child: FacetdColumn(
                gap: FacetdSpacingRole.sm,
                shrinkWrap: true,
                children: <FacetdNode>[
                  FacetdTextField(
                    fieldKey: 'task-title',
                    label: 'Task title',
                    value: state.draft,
                    errorText: state.errorText,
                    onChanged: setDraft,
                    onSubmitted: (_) => unawaited(submit()),
                  ),
                  FacetdButton(
                    label: 'Add task',
                    icon: FacetdIcon.add,
                    enabled: !state.submitting,
                    loading: state.submitting,
                    onPressed: () => unawaited(submit()),
                  ),
                ],
              ),
            ),
            FacetdCard(
              child: state.tasks.isEmpty
                  ? const FacetdText(
                      'No tasks yet.',
                      color: FacetdSurfaceRole.textSecondary,
                    )
                  : FacetdColumn(
                      gap: FacetdSpacingRole.sm,
                      shrinkWrap: true,
                      children: <FacetdNode>[
                        for (final title in state.tasks)
                          FacetdListTile(
                            title: title,
                            leadingIcon: FacetdIcon.checkCircleOutline,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pure-Dart MFE source specification compiled via `@MicroFrontendTarget` into
/// both Flutter (`launchpad_tasks_flutter_mfe`) and Jaspr
/// (`launchpad_tasks_jaspr_mfe`).
@MicroFrontend(
  'launchpad_tasks',
  requires: <String, String>{'launchpad_tasks': '^0.1.0'},
)
class LaunchpadTasksFeature {
  const LaunchpadTasksFeature();

  static void onRegister(MicroContractBus bus, MicroScope scope) {
    final store = LaunchpadTaskStore();
    scope.registerSingleton<LaunchpadTaskStore>(store);
    final subscription = bus.registerIntentHandler<AddTaskIntent, TaskResult>(
      (intent) => store.add(intent, bus),
    );
    scope.onDispose(subscription.cancel);
  }

  @MicroRoute(LaunchpadRoutes.tasks, id: 'tasks')
  static FacetdViewController<LaunchpadTasksState> tasksPage(
    FacetdViewContext context,
  ) => LaunchpadTasksController(context);
}
