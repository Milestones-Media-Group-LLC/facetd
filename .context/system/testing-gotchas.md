# Testing Gotchas

Known Flutter, Dart VM, fake-async, and golden-testing edge cases across `flutter_mfe` test suites:

- **Fake-async deferred `loadLibrary()`:** Under `flutter test` fake-async, only the first deferred `loadLibrary()` per isolate completes on its own. Host widget tests call `setUpAll(warmUpFederatedLibraries)` before exercising `MicroFederationRegistry` / `MicroApp`.
- **Perpetual dashboard spinner:** The host dashboard renders a repeating progress indicator, so `pumpAndSettle()` never settles while it is the top route. Use fixed `tester.pump(Duration(...))` calls instead.
- **Isolate (`compute`) deadlocks under `runAsync`:** Awaiting a real isolate (`compute`) from fake-async test code can deadlock inside `tester.runAsync`. Inject an inline `IsolateManager` subclass (see [`apps/host_shell/test/federation_integration_test.dart`](../../apps/host_shell/test/federation_integration_test.dart)) or alternate `runAsync(delay)` with `pump()`.
- **`ElevatedButton.icon` finder trap:** `find.widgetWithText(ElevatedButton, ...)` does not match `ElevatedButton.icon` (which instantiates a private subclass). Match button labels with `find.text(...)` instead.
- **Pixel golden tests:** Golden tests live under `test/goldens/` and carry `@Tags(['golden'])` (excluded by `melos run test:changed`). Call `setUpAll(loadGoldenFonts)` and use `tokenTheme` / `goldenThemes` from `package:design_tokens_flutter/testing.dart` (bundled Roboto in `packages/design_tokens_flutter/test_fonts`, `MaterialIcons` from `FLUTTER_ROOT`). Reference PNGs are rendered on macOS; `.github/workflows/goldens.yaml` is the only CI job that compares them.
- **Animated theme switching:** After switching theme presets in a widget test, pump several frames — each `ButtonStyleButton` runs its own `AnimatedTheme` that starts only once the outer app theme animation completes.
