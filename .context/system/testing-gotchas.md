# Testing gotchas (canonical)

Moved verbatim from CLAUDE.md (now a thin shim).

## Gotchas

- Under `flutter test` fake-async, only the first deferred `loadLibrary()` per isolate completes on its own; host widget tests call `setUpAll(warmUpFederatedLibraries)` before exercising the registry.
- The host dashboard has a perpetual spinner, so `pumpAndSettle` never settles while it is the top route — pump fixed durations instead.
- Awaiting a real isolate (`compute`) from fake-async code deadlocks inside `tester.runAsync`; inject an inline `IsolateManager` subclass (see `federation_integration_test.dart`) or alternate `runAsync(delay)` with `pump()`.
- Golden tests are `@Tags(['golden'])` files under `test/goldens/`; call `setUpAll(loadGoldenFonts)` and use `tokenTheme` / `goldenThemes` from `package:design_tokens/testing.dart` (bundled Roboto in `packages/design_tokens/test_fonts`, MaterialIcons from `FLUTTER_ROOT`). CI runs them only on macOS (`.github/workflows/goldens.yaml`).
- After switching theme presets in a widget test, pump several frames: each `ButtonStyleButton` runs its own `AnimatedTheme` that only starts once the app theme animation has finished.
- `find.widgetWithText(ElevatedButton, ...)` does not match `ElevatedButton.icon` (private subclass); use `find.text(...)`.
