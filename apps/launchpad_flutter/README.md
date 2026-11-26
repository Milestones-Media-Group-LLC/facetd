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

The annotation-driven host and module generate their own federation wiring,
route descriptors and standalone feature sandbox. The pure Dart contract graph
is checked against the generated descriptor. Native platform runners, real
browser/device smoke gates, the Jaspr peer and CLI remain follow-up work;
no claim of complete #105 or #124.

The data is in memory and resets when the session ends. The original
host_shell showcase remains a separate regression target.
