# Launchpad — Flutter starter

A small, original task-list example using the actual framework: one session,
one independently loaded feature, a pure Dart contract, a scoped route boundary,
and a host count projected from a typed event. No external service is needed.

From the workspace root:

```bash
dart pub get
cd apps/launchpad_flutter
flutter run -d chrome
flutter test
flutter build web
```

Open Tasks, submit an empty title (cancelled), then add a task. Return to the
host: its task count updates from TaskAdded, not a direct feature import.
Reopen Tasks to see the session-owned list.

This starter uses `@MicroHost` (`lib/app.dart` -> `lib/app.host.g.dart`) and
mounts [`launchpad_tasks_flutter_mfe`](../../features/launchpad_tasks_flutter_mfe)
which targets the shared pure-Dart
[`launchpad_tasks_feature`](../../packages/launchpad_tasks_feature) alongside its
SSR/CSS Jaspr peer [`launchpad_jaspr`](../launchpad_jaspr). Native platform
runners and real browser/device smoke gates remain follow-up work.

The data is in memory and resets when the session ends. The original
host_shell showcase remains a separate regression target.
