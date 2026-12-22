# How Facetd Compares to BLoC, Riverpod 3, GetX, and `go_router`

When teams evaluate **Facetd**, they usually compare it against the tools they already combine to build Flutter apps: **BLoC (`flutter_bloc`)**, **Riverpod 3**, **GetX**, and **`go_router`**.

Those libraries occupy different layers of the stack:

- **BLoC** and **Riverpod 3** are **intra-feature state management and dependency injection** libraries.
- **`go_router`** is an **application router**.
- **GetX** is an **all-in-one Flutter toolkit** (reactive state, service locator, routing, and responsive helpers).
- **Facetd** is a **compile-time federated microfrontend and dual-renderer (Flutter + Jaspr SSR) framework** that includes ergonomic controllers, DAG-scoped DI, sealed responsive viewport builders, typed route graphs, subtree rendering fault boundaries, and CI architecture lints.

> **Scope precision:** Facetd uses compile-time federation, not independently deployed remote runtime bundles. `MicroBoundary` contains rendering/build exceptions to a route subtree; it is not an OS process or security sandbox. Shared pure-Dart UI applies to `facetd_ui` primitives (and `FacetdCustomSlot` escape hatches), not arbitrary Flutter widgets.

---

## Capability Matrix

| Capability | Facetd | BLoC (`flutter_bloc`) | Riverpod 3 | GetX | `go_router` (+ `Provider`) |
| --- | --- | --- | --- | --- | --- |
| **Primary scope** | Microfrontend composition, contracts, routing, scoped DI & dual-renderer UI | Event/state streams & widget bindings | Reactive providers, caching & compile-safe DI | All-in-one state, global DI, routing & UI helpers | Declarative URL routing (+ widget-tree DI) |
| **State & view controllers** | `FacetdViewController<T>` (pure Dart) or custom Flutter widgets | `Bloc<E, S>` / `Cubit<S>` | `Notifier` / `AsyncNotifier` (`@riverpod`) | `GetxController` + `.obs` (`Rx<T>`) | `ChangeNotifier` / `ValueNotifier` |
| **Scoped DI & lifetimes** | `MicroScope` + ref-counted `DagScopePool` (`route > mount > shell > module > root`), LIFO async disposal | Widget-tree `RepositoryProvider` / `BlocProvider` | `ProviderScope` overrides + `ref.onDispose` / `autoDispose` | Global `Get.put` / `Get.lazyPut` / `Bindings` | Widget-tree `Provider` / `MultiProvider` |
| **Cross-feature isolation in CI** | Built-in (`facetd_lint` `INV-01` forbids feature-to-feature imports) | Convention only (or external lint config) | Convention only (providers are importable anywhere) | Convention only (`Get.find<T>()` is global) | Convention only |
| **Semantic contract locks** | Built-in (`@MicroContract` + committed `contract.lock.json`, `INV-06`) | None | None | None | None |
| **Routing & nested shells** | Generated DAG router (`@MicroRoute`, `@MicroHost`, `ShellNavigator`, typed params) | External router required | External router required | `GetMaterialApp` / `GetPage` | `GoRouter` / `ShellRoute` / `StatefulShellRoute` |
| **Deferred chunks & zero-byte ACL gates** | Generated `deferred as` MFE imports (`INV-07`) + `CapabilityGrants` evaluated *before* chunk load | Manual | Manual | Manual | Manual `deferred as` wrappers; redirects run in eager router code |
| **Subtree crash containment** | Automatic `MicroBoundary` per mounted route with retry & `MicroFaultReporter` (`INV-05`) | None (`ErrorWidget` / app-wide handler) | Provider error state (`AsyncError`), no widget layout boundary | None | None |
| **Responsive viewport builders** | Sealed unions (`FacetdViewportNode` / `FacetdViewportBuilder`: `.wide()`..`.watch()` + `portrait`/`landscape`), box-aware in Flutter & `@media` CSS in Jaspr SSR | None | None | `GetResponsiveView` (`.desktop()`..`.watch()`, window-global Flutter only) | None |
| **Flutter + Jaspr SSR portability** | Single-source pure-Dart runtime, contracts, tokens & `facetd_ui` lowered to Material 3 and Jaspr HTML/CSS | Pure-Dart `bloc` core; UI is Flutter-only | Pure-Dart `riverpod` container; UI is Flutter-only | Flutter-only | Flutter-only |
| **Standalone feature sandboxes** | Generated `*.sandbox.g.dart` workbench per MFE | Manual harness | Manual harness | Manual harness | Manual harness |

---

## Side-by-Side Code Comparisons

### 1. Feature State & View Controllers

#### BLoC vs. Facetd

BLoC separates events, states, blocs, and Flutter widget builders across multiple boilerplate classes. Facetd's `FacetdViewController<TState>` keeps immutable state transitions direct and pure Dart — so the same controller can drive both Flutter Material 3 and Jaspr SSR without importing `package:flutter`.

<table>
<tr>
<th>BLoC (<code>flutter_bloc</code>)</th>
<th>Facetd (<code>facetd_ui</code> — Flutter + Jaspr SSR)</th>
</tr>
<tr>
<td>

```dart
// Flutter-coupled UI; separate Event + Bloc + BlocProvider
sealed class TasksEvent {}
final class DraftChanged extends TasksEvent {
  DraftChanged(this.text);
  final String text;
}
final class TaskSubmitted extends TasksEvent {}

class TasksBloc extends Bloc<TasksEvent, TasksState> {
  TasksBloc(this._repo) : super(const TasksState()) {
    on<DraftChanged>((e, emit) =>
        emit(state.copyWith(draft: e.text)));
    on<TaskSubmitted>((e, emit) async {
      if (state.draft.trim().isEmpty) return;
      await _repo.add(state.draft.trim());
      emit(TasksState(tasks: _repo.snapshot));
    });
  }
  final TaskRepository _repo;
}

// Widget tree wiring
BlocProvider(
  create: (ctx) => TasksBloc(ctx.read<TaskRepository>()),
  child: BlocBuilder<TasksBloc, TasksState>(
    builder: (ctx, state) => Column(
      children: [
        TextField(
          onChanged: (v) =>
              ctx.read<TasksBloc>().add(DraftChanged(v)),
        ),
        FilledButton(
          onPressed: () =>
              ctx.read<TasksBloc>().add(TaskSubmitted()),
          child: const Text('Add'),
        ),
      ],
    ),
  ),
);
```

</td>
<td>

```dart
// 100% pure Dart: zero Flutter imports, renders to M3 & SSR
final class TasksController
    extends FacetdViewController<TasksState> {
  TasksController(FacetdViewContext context)
    : _store = context.scope.get<TaskStore>(),
      super(context, const TasksState());

  final TaskStore _store;

  void setDraft(String text) =>
      emit(state.copyWith(draft: text));

  Future<void> submit() async {
    final res = await bus.dispatch<AddTaskIntent, TaskResult>(
      AddTaskIntent(state.draft),
    );
    if (res is MicroCompleted<TaskResult>) {
      emit(TasksState(tasks: _store.snapshot));
    }
  }

  @override
  FacetdNode build(TasksState state) => FacetdColumn(
    gap: FacetdSpacingRole.sm,
    children: [
      FacetdTextField(
        fieldKey: 'title',
        label: 'Task',
        value: state.draft,
        onChanged: setDraft,
      ),
      FacetdButton(label: 'Add', onPressed: submit),
    ],
  );
}
```

</td>
</tr>
</table>

#### Riverpod 3 & GetX vs. Facetd

Riverpod 3 provides compile-safe reactive graphs via top-level providers (`@riverpod`), while GetX optimizes for minimal keystrokes via mutable `.obs` fields and global `Get.put()`. Facetd delivers GetX-level conciseness (`emit(...)`, `scope.get<T>()`, `onDispose(...)`) with Riverpod-grade scoped lifetimes and zero global mutable singletons.

<table>
<tr>
<th>Riverpod 3 / GetX</th>
<th>Facetd</th>
</tr>
<tr>
<td>

```dart
// --- Riverpod 3 (@riverpod Notifier + ConsumerWidget) ---
@riverpod
class Counter extends _$Counter {
  @override
  int build() => 0;
  void increment() => state++;
}

class CounterCard extends ConsumerWidget {
  const CounterCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(counterProvider);
    return FilledButton(
      onPressed: () =>
          ref.read(counterProvider.notifier).increment(),
      child: Text('Count: $count'),
    );
  }
}

// --- GetX (global locator + mutable .obs) ---
class CounterController extends GetxController {
  final count = 0.obs;
  void increment() => count.value++;
}

// Registered globally; easy to leak across routes/tests:
final c = Get.put(CounterController());
Obx(() => FilledButton(
  onPressed: c.increment,
  child: Text('Count: ${c.count}'),
));
```

</td>
<td>

```dart
// Scoped to the mounted route; disposed automatically on pop
final class CounterController
    extends FacetdViewController<int> {
  CounterController(FacetdViewContext context)
    : super(context, 0);

  @override
  void init() {
    final sub = bus.on<ExternalReset>().listen((_) => emit(0));
    onDispose(sub.cancel); // LIFO cleanup on route pop
  }

  void increment() => emit(state + 1);

  @override
  FacetdNode build(int count) => FacetdButton(
    label: 'Count: $count',
    onPressed: increment,
  );
}
```

</td>
</tr>
</table>

---

### 2. Cross-Feature Communication & CI Boundaries

In standard BLoC, Riverpod 3, or GetX workspaces, nothing stops `catalog` from importing `checkout`'s internal providers, blocs, or models. Over time, features tangle into a distributed monolith.

In Facetd, `catalog_mfe` **cannot** import `checkout_mfe` (`INV-01`). All cross-feature calls flow over `MicroContractBus` through a pure-Dart `@MicroContract` package whose public surface is locked in `contract.lock.json` (`INV-06`) and resolved exhaustively via `MicroResolution<R>` (`MicroCompleted`, `MicroCancelled`, `MicroFaulted`).

<table>
<tr>
<th>Direct Coupling (Riverpod / BLoC / GetX)</th>
<th>Facetd Contract Bus (<code>INV-01</code>, <code>INV-03</code>, <code>INV-06</code>)</th>
</tr>
<tr>
<td>

```dart
// Inside features/catalog/product_tile.dart
// Directly imports checkout's implementation package!
import 'package:checkout/state/checkout_notifier.dart';
import 'package:checkout/ui/checkout_sheet.dart';

Future<void> onOneClickBuy(
  BuildContext context,
  WidgetRef ref,
  String sku,
) async {
  // Tightly coupled to checkout internals & error behavior:
  try {
    final order = await ref
        .read(checkoutNotifierProvider.notifier)
        .buyImmediate(sku);
    if (order != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CheckoutReceiptSheet(order: order),
        ),
      );
    }
  } catch (e) {
    // Unstructured exceptions across team boundaries
  }
}
```

</td>
<td>

```dart
// Inside features/catalog_mfe/lib/product_tile.dart
// Imports ONLY pure-Dart checkout_contract (enforced in CI)
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

Future<void> onOneClickBuy(
  BuildContext context,
  String sku,
) async {
  final scope = MicroScopeProvider.of(context);
  final res = await scope.bus
      .dispatch<OneClickBuyIntent, CartModifiedResult>(
        OneClickBuyIntent(productId: sku),
      );

  // Compile-time exhaustive sealed resolution:
  switch (res) {
    case MicroCompleted(:final value):
      await MicroNavigation.of(context).push(
        CheckoutRoutes.cart(value.cartId),
      );
    case MicroCancelled(:final reason):
      showNotice(reason);
    case MicroFaulted(:final error):
      reportHandledFault(error);
  }
}
```

</td>
</tr>
</table>

---

### 3. Scoped Dependency Injection & Lifetimes

GetX's `Get.find<T>()` relies on a global ambient map where missing bindings fail at runtime and route teardown depends on route-name heuristics. Riverpod 3 scopes state via manual `ProviderScope(overrides: [...])` subtrees.

Facetd's `CompositeMicroScope` and ref-counted `DagScopePool` align DI lifetimes directly with the **navigation DAG** (`route > innerMount > outerMount > shell > module > root`), sharing shell/mount services while at least one child route is active and running LIFO async disposal as soon as the last route pops.

<table>
<tr>
<th>GetX Global Locator / Riverpod Subtree Overrides</th>
<th>Facetd DAG-Scoped DI (<code>MicroScope</code> + <code>DagScopePool</code>)</th>
</tr>
<tr>
<td>

```dart
// --- GetX: ambient global registry ---
class CheckoutBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PaymentGateway>(() => StripeGateway());
  }
}
// Anywhere in the app (even outside checkout):
final gw = Get.find<PaymentGateway>(); // runtime throw if unmounted

// --- Riverpod 3: manual widget subtree override ---
@Riverpod(keepAlive: false)
PaymentGateway paymentGateway(Ref ref) =>
    throw UnimplementedError('Must override in Checkout subtree');

ProviderScope(
  overrides: [
    paymentGatewayProvider.overrideWithValue(StripeGateway()),
  ],
  child: const CheckoutSubtree(),
);
```

</td>
<td>

```dart
// Bound declaratively to the navigation DAG in @MicroHost:
final host = $StorefrontMicroApp(
  bus: bus,
  rootScope: rootScope,
  shellScopes: {
    'workspace_shell': (parent) {
      final scope = parent.createChildScope();
      final session = WorkspaceSession();
      scope.registerSingleton<WorkspaceSession>(session);
      scope.onDispose(session.close); // async LIFO teardown
      return scope;
    },
  },
  mountScopes: {
    'checkout_mount': (parent) => parent.createChildScope()
      ..registerLazySingleton<PaymentGateway>(StripeGateway.new),
  },
  // ...
);

// Inside any mounted checkout route or controller:
// Resolves route -> mount -> shell -> module -> root
final gw = MicroScopeProvider.of(context).get<PaymentGateway>();
```

</td>
</tr>
</table>

---

### 4. Responsive Viewport Builders

GetX popularized `.desktop()`, `.tablet()`, `.phone()`, and `.watch()` on `GetResponsiveView`, but ties them to Flutter `Widget` inheritance and the full window's `MediaQuery` — which breaks when a feature is mounted inside a narrower split-pane shell and cannot render server-side HTML/CSS.

Facetd brings the same fluent `.wide()`, `.desktop()`, `.tablet()`, `.phone()`, `.watch()` ergonomics — plus optional `portrait` and `landscape` builders — built on **exhaustive Dart 3 `sealed` unions** (`FacetdViewportClass`, `ViewportOrientation`). In Flutter it measures the MFE's actual `LayoutBuilder` box constraints; in Jaspr SSR it emits zero-flash `@media` CSS classes.

<table>
<tr>
<th>GetX (<code>GetResponsiveView</code>)</th>
<th>Facetd Sealed Viewports (Flutter + Jaspr SSR)</th>
</tr>
<tr>
<td>

```dart
// Flutter-only; reads full window width (ignores split panes)
// No .wide() tier; no portrait/landscape per tier; non-sealed
class CatalogView extends GetResponsiveView<CatalogCtrl> {
  CatalogView({super.key});

  @override
  Widget? desktop() => const ThreeColCatalog();

  @override
  Widget? tablet() => const TwoColCatalog();

  @override
  Widget? phone() => const SingleColCatalog();

  @override
  Widget? watch() => const CompactWatchCatalog();
}
```

</td>
<td>

```dart
// 1. Pure-Dart AST (lowers to LayoutBuilder in Flutter
//    and zero-flash @media CSS in Jaspr SSR):
const FacetdViewportNode()
  .wide(landscape: _fourColGrid, portrait: _threeColGrid)
  .desktop(all: _threeColGrid)
  .tablet(landscape: _threeColGrid, portrait: _twoColGrid)
  .phone(all: _singleColList)
  .watch(all: _glanceableCard);

// 2. Or exhaustive pattern matching in any Flutter widget:
final cols = switch (context.viewportOf()) {
  WideViewport(orientation: LandscapeViewport()) => 4,
  WideViewport(orientation: PortraitViewport()) ||
  DesktopViewport() => 3,
  TabletViewport(orientation: LandscapeViewport()) => 3,
  TabletViewport(orientation: PortraitViewport()) => 2,
  PhoneViewport() || WatchViewport() => 1,
};
```

</td>
</tr>
</table>

---

### 5. Routing, Deferred Chunks & Crash Containment

With `go_router` or `GetPage`, route tables typically import every feature package eagerly, authorization redirects run inside already-bundled code, and an uncaught build exception in one feature tears down the visible route view.

With Facetd, hosts import only tiny `const` pure-Dart `*.descriptor.g.dart` specs eagerly (`INV-07`). `CapabilityGrants` ACL checks run on the graph **before** any deferred MFE chunk is fetched, and every mounted MFE route is automatically wrapped in `MicroBoundary` (`INV-05`) with a per-route child `MicroScope` and retry recovery.

<table>
<tr>
<th><code>go_router</code> (Eager Imports &amp; Uncontained Throws)</th>
<th>Facetd (<code>@MicroRoute</code> + <code>@MicroHost</code> + <code>MicroBoundary</code>)</th>
</tr>
<tr>
<td>

```dart
// Eagerly imports feature implementation into main bundle
import 'package:admin_reports/admin_reports_page.dart';

final router = GoRouter(
  routes: [
    GoRoute(
      path: '/reports/:reportId',
      redirect: (context, state) =>
          hasCap(context, 'reports.read') ? null : '/denied',
      builder: (context, state) {
        // Uncaught build error here breaks the active screen
        return AdminReportsPage(
          reportId: state.pathParameters['reportId']!,
        );
      },
    ),
  ],
);
```

</td>
<td>

```dart
// In features/reports_mfe:
@MicroFrontend('reports', requires: {'reports': '^1.0.0'})
class ReportsModule {
  @MicroRoute(
    '/reports/:reportId',
    id: 'detail',
    requiredCaps: {'reports.read'},
  )
  static Widget detail(
    BuildContext context,
    @PathParam('reportId') String reportId,
  ) => ReportsDetailPage(reportId: reportId);
}

// In apps/host_shell (imports ONLY pure-Dart descriptor!):
// Codegen emits `deferred as`, checks `reports.read` BEFORE
// loading the chunk, and wraps the route in `MicroBoundary`.
@MicroHost(
  host: [PageNodeSpec(id: 'home', segments: [])],
  mounts: [
    Mount(
      reportsDescriptor,
      under: 'home',
      addressId: ReportsDetailAddress.nodeId,
    ),
  ],
)
class AppHost {
  const AppHost();
}
```

</td>
</tr>
</table>

---

## Brownfield & "Better Together": Wrapping BLoC or Riverpod 3

You do **not** have to rewrite existing BLoC or Riverpod 3 features to adopt Facetd.

Because a Flutter `@MicroFrontend` route returns any `Widget`, an existing team can keep **Riverpod 3** or **BLoC** for *internal* state inside its MFE package while using Facetd for the things intra-feature state libraries do not provide:

1. **CI-enforced feature isolation (`INV-01`)** and **locked contracts (`INV-06`)** over `MicroContractBus`.
2. **Deferred MFE chunk loading (`INV-07`)** and **pre-load `CapabilityGrants` ACL gating**.
3. **Subtree crash containment (`MicroBoundary`, `INV-05`)** and **standalone `*.sandbox.g.dart` workbenches**.

```dart
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'src/checkout_bloc.dart';
import 'src/checkout_screen.dart';

part 'checkout_module.mfe.g.dart';

@MicroFrontend('checkout', requires: {'checkout': '^1.0.0'})
class CheckoutModule {
  static void onRegister(MicroContractBus bus, MicroScope scope) {
    final repo = CheckoutRepository();
    scope.registerSingleton<CheckoutRepository>(repo);
    final sub = bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>(
      (intent) => repo.startCheckout(intent.cartId),
    );
    scope.onDispose(sub.cancel);
  }

  @MicroRoute('/checkout/:cartId', id: 'cart')
  static Widget cartPage(
    BuildContext context,
    @PathParam('cartId') String cartId,
  ) {
    final scope = MicroScopeProvider.of(context);
    // Keep BLoC (or a Riverpod ProviderScope) private to this MFE:
    return BlocProvider<CheckoutBloc>(
      create: (_) => CheckoutBloc(
        repository: scope.get<CheckoutRepository>(),
        bus: scope.bus,
        cartId: cartId,
      ),
      child: const CheckoutScreen(),
    );
  }
}
```

When adopting Facetd incrementally in an existing workspace with legacy `ThemeData` or custom folder roots, relax visual-token or UI-import lints while keeping contract and MFE isolation strict:

```bash
dart run facetd_lints:facetd_lint --disable=INV-04,INV-08 --roots=packages,features,apps
```

---

## Objective Criticisms and Limitations

Facetd is not universally superior. Adopting it comes with real trade-offs:

- **Development overhead:** Contracts, `@MicroContract` / `@MicroFrontend` annotations, generated descriptors, `contract.lock.json`, and `INV-01..INV-08` lints add upfront ceremony. Start with the minimal 4-package Flutter path (`facetd_core`, `facetd_runtime`, `facetd_flutter`, `facetd_lints`) and add tokens, Jaspr, or `facetd_ui` only when needed.
- **Framework dependence:** Routing, `MicroScope` DI, `MicroContractBus`, design tokens, and shared UI are tightly integrated; replacing those layers later carries a real migration cost.
- **Compile-time federation:** Features remain part of the application's build and release process via deferred chunks. This is not arbitrary runtime plugin installation or independent remote bundle deployment.
- **Fault containment:** `MicroBoundary` isolates synchronous rendering failures and explicitly guarded async actions (`captureError` / `runGuarded`), not OS- or process-level isolation.
- **Security:** Capability checks gate client-side routes and UI surfaces only; they are never a substitute for server-side authorization.
- **Contract bus limitations:** `MicroContractBus` is an in-process handler registry and broadcast stream—not a durable event store, transactional message bus, or distributed messaging system.
- **Shared UI limitations:** The sealed `FacetdNode` hierarchy supports a finite set of abstractions. Media playback (`FacetdVideo`, `FacetdAudio`) uses native HTML in Jaspr and `MicroScope`-resolved delegates in Flutter, keeping core packages dependency-free. Complex editors and highly customized app-specific interfaces should use `FacetdCustomSlot` or renderer-specific implementations.

---

## When to Choose What

- **Choose BLoC or Riverpod 3 + `go_router` alone** when you have a small, single-team Flutter-only application where every screen lives in one shared package, deferred module isolation is unnecessary, and you have no Jaspr SSR surface.
- **Choose GetX** only for quick, single-developer Flutter prototypes where global service-locator trade-offs and lack of compile-time contract boundaries are acceptable.
- **Choose Facetd** (either pure `facetd_ui` + `MicroScope`, or wrapping internal Riverpod/BLoC features) when:
  - Multiple features or teams share a growing codebase and you want **architecture boundaries enforced in CI** rather than by code-review vigilance.
  - You want **GetX-grade ergonomics** (fluent viewport builders, concise controllers, declarative `@MicroRoute`s) paired with **Riverpod-grade scoped lifetimes and Dart 3 sealed-union safety**.
  - You need **deferred chunk loading**, **capability-gated routes**, **route-level rendering fault containment**, or **single-source features shared across Flutter and Jaspr SSR** (including [hybrid Jaspr SSR + deferred Flutter Web islands](hybrid-jaspr-flutter-islands.md)).
