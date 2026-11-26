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

This initial slice uses explicit MicroApp composition and an authored pure
descriptor, not generated federation files. It makes the underlying runtime
visible for teaching and avoids fabricating codegen output. The generated
starter, native platform runners, real browser/device smoke gates and Jaspr
peer are follow-up work; no claim of complete #105 or #124.

The data is in memory and resets when the session ends. The original
host_shell showcase remains a separate regression target.
