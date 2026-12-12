import 'package:design_tokens_core/design_tokens_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// Exposes [MfeCssDesignTokens] (and optional dark tokens) to a Jaspr subtree.
class MfeJasprThemeProvider extends InheritedComponent {
  final MfeCssDesignTokens tokens;
  final MfeCssDesignTokens? darkTokens;
  final bool dark;

  const MfeJasprThemeProvider({
    super.key,
    required this.tokens,
    this.darkTokens,
    this.dark = false,
    required super.child,
  });

  /// Returns the nearest [MfeCssDesignTokens], or `null` when none is mounted.
  static MfeCssDesignTokens? maybeOf(BuildContext context) {
    final provider = context
        .dependOnInheritedComponentOfExactType<MfeJasprThemeProvider>();
    if (provider == null) return null;
    if (provider.dark) {
      return provider.darkTokens ?? MfeCssDesignTokens.dark();
    }
    return provider.tokens;
  }

  /// Returns the nearest [MfeCssDesignTokens], defaulting to
  /// [MfeCssDesignTokens.baseline].
  static MfeCssDesignTokens of(BuildContext context) =>
      maybeOf(context) ?? MfeCssDesignTokens.baseline();

  @override
  bool updateShouldNotify(MfeJasprThemeProvider oldComponent) =>
      oldComponent.tokens != tokens ||
      oldComponent.darkTokens != darkTokens ||
      oldComponent.dark != dark;
}

/// Convenience getter for tokenized CSS metadata inside Jaspr build methods.
extension MfeJasprTokensContext on BuildContext {
  MfeCssDesignTokens get cssTokens => MfeJasprThemeProvider.of(this);
}

/// Builds the full CSS stylesheet (W3C DTCG custom properties plus Material 3
/// layout, surface, typography, input, button, card, and tile rules) shared by
/// Jaspr MFEs and hosts.
String mfeUiStylesheet({
  MfeCssDesignTokens? light,
  MfeCssDesignTokens? dark,
}) {
  final resolvedLight = light ?? MfeCssDesignTokens.baseline();
  final resolvedDark = dark ?? MfeCssDesignTokens.dark();
  final buffer = StringBuffer()
    ..writeln(resolvedLight.toCssStylesheet(darkTokens: resolvedDark))
    ..writeln(_mfeComponentCss);
  return buffer.toString();
}

/// Renders an inline `<style>` element containing [mfeUiStylesheet].
Component mfeUiStyleElement({
  MfeCssDesignTokens? light,
  MfeCssDesignTokens? dark,
  Key? key,
}) {
  return Component.element(
    tag: 'style',
    key: key,
    children: <Component>[
      RawText(mfeUiStylesheet(light: light, dark: dark)),
    ],
  );
}

const String _mfeComponentCss = '''
*, *::before, *::after {
  box-sizing: border-box;
}

html, body {
  margin: 0;
  padding: 0;
  background-color: var(--mfe-surface-background);
  color: var(--mfe-surface-text-primary);
  font-family: var(--mfe-typography-body-md-font-family);
  font-size: var(--mfe-typography-body-md-font-size);
  font-weight: var(--mfe-typography-body-md-font-weight);
  line-height: var(--mfe-typography-body-md-line-height);
  -webkit-font-smoothing: antialiased;
}

.mfe-scaffold {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  color: var(--mfe-surface-text-primary);
}

.mfe-app-bar {
  min-height: 56px;
  display: flex;
  align-items: center;
  gap: var(--mfe-spacing-sm);
  padding: 0 var(--mfe-spacing-md);
  background-color: var(--mfe-surface-surface);
  color: var(--mfe-surface-text-primary);
  border-bottom: 1px solid var(--mfe-surface-border);
}

.mfe-app-bar-back {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  padding: 0;
  border: none;
  border-radius: 9999px;
  background-color: transparent;
  color: var(--mfe-surface-text-primary);
  cursor: pointer;
}

.mfe-app-bar-back:hover {
  opacity: 0.8;
}

.mfe-app-bar-title {
  flex: 1 1 auto;
  margin: 0;
  color: var(--mfe-surface-text-primary);
}

.mfe-app-bar-actions {
  display: flex;
  align-items: center;
  gap: var(--mfe-spacing-sm);
}

.mfe-scaffold-body {
  flex: 1 1 auto;
  display: flex;
  flex-direction: column;
}

.mfe-centered {
  width: 100%;
  flex: 1 1 auto;
  display: flex;
  align-items: center;
  justify-content: center;
}

.mfe-constrained {
  width: 100%;
}

.mfe-column {
  display: flex;
  flex-direction: column;
}

.mfe-column-scroll {
  overflow-y: auto;
}

.mfe-row {
  display: flex;
  flex-direction: row;
}

.mfe-card {
  display: block;
}

.mfe-card-bordered {
  border: 1px solid var(--mfe-surface-border);
}

.mfe-elevation-none {
  box-shadow: var(--mfe-elevation-none);
}

.mfe-elevation-low {
  box-shadow: var(--mfe-elevation-low);
}

.mfe-elevation-medium {
  box-shadow: var(--mfe-elevation-medium);
}

.mfe-elevation-high {
  box-shadow: var(--mfe-elevation-high);
}

.mfe-type-heading-lg {
  font-family: var(--mfe-typography-heading-lg-font-family);
  font-size: var(--mfe-typography-heading-lg-font-size);
  font-weight: var(--mfe-typography-heading-lg-font-weight);
  line-height: var(--mfe-typography-heading-lg-line-height);
  letter-spacing: var(--mfe-typography-heading-lg-letter-spacing, normal);
}

.mfe-type-heading-md {
  font-family: var(--mfe-typography-heading-md-font-family);
  font-size: var(--mfe-typography-heading-md-font-size);
  font-weight: var(--mfe-typography-heading-md-font-weight);
  line-height: var(--mfe-typography-heading-md-line-height);
  letter-spacing: var(--mfe-typography-heading-md-letter-spacing, normal);
}

.mfe-type-body-md {
  font-family: var(--mfe-typography-body-md-font-family);
  font-size: var(--mfe-typography-body-md-font-size);
  font-weight: var(--mfe-typography-body-md-font-weight);
  line-height: var(--mfe-typography-body-md-line-height);
  letter-spacing: var(--mfe-typography-body-md-letter-spacing, normal);
}

.mfe-type-caption {
  font-family: var(--mfe-typography-caption-font-family);
  font-size: var(--mfe-typography-caption-font-size);
  font-weight: var(--mfe-typography-caption-font-weight);
  line-height: var(--mfe-typography-caption-line-height);
  letter-spacing: var(--mfe-typography-caption-letter-spacing, normal);
}

.mfe-field {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.mfe-field-label {
  font-family: var(--mfe-typography-caption-font-family);
  font-size: var(--mfe-typography-caption-font-size);
  font-weight: var(--mfe-typography-caption-font-weight);
  line-height: var(--mfe-typography-caption-line-height);
  color: var(--mfe-surface-text-secondary);
}

.mfe-field-form {
  margin: 0;
  padding: 0;
}

.mfe-field-input {
  width: 100%;
  padding: 14px 12px;
  border: 1px solid var(--mfe-surface-border);
  border-radius: var(--mfe-radius-small);
  background-color: var(--mfe-surface-surface);
  color: var(--mfe-surface-text-primary);
  font-family: var(--mfe-typography-body-md-font-family);
  font-size: var(--mfe-typography-body-md-font-size);
  line-height: var(--mfe-typography-body-md-line-height);
  outline: none;
  transition: border-color var(--mfe-motion-fast) ease;
}

.mfe-field-input:focus {
  border-color: var(--mfe-surface-primary);
  border-width: 2px;
  padding: 13px 11px;
}

.mfe-field--error .mfe-field-input {
  border-color: var(--mfe-surface-error);
}

.mfe-field--error .mfe-field-label {
  color: var(--mfe-surface-error);
}

.mfe-field-error {
  font-family: var(--mfe-typography-caption-font-family);
  font-size: var(--mfe-typography-caption-font-size);
  font-weight: var(--mfe-typography-caption-font-weight);
  line-height: var(--mfe-typography-caption-line-height);
  color: var(--mfe-surface-error);
}

.mfe-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: var(--mfe-spacing-sm);
  min-width: 64px;
  min-height: 48px;
  padding: 0 var(--mfe-spacing-md);
  border-radius: var(--mfe-radius-medium);
  font-family: var(--mfe-typography-body-md-font-family);
  font-size: var(--mfe-typography-body-md-font-size);
  font-weight: 500;
  line-height: var(--mfe-typography-body-md-line-height);
  text-decoration: none;
  cursor: pointer;
  transition: opacity var(--mfe-motion-fast) ease;
}

.mfe-btn:hover:not(:disabled) {
  opacity: 0.92;
  text-decoration: none;
}

.mfe-btn:disabled {
  opacity: 0.48;
  cursor: not-allowed;
}

.mfe-btn-filled {
  background-color: var(--mfe-surface-primary);
  color: var(--mfe-surface-on-primary);
  border: none;
}

.mfe-btn-outlined {
  background-color: transparent;
  color: var(--mfe-surface-primary);
  border: 1px solid var(--mfe-surface-border);
}

.mfe-btn-text {
  background-color: transparent;
  color: var(--mfe-surface-primary);
  border: none;
}

.mfe-list-tile {
  display: flex;
  align-items: center;
  gap: var(--mfe-spacing-md);
  min-height: 48px;
  padding: var(--mfe-spacing-sm) var(--mfe-spacing-md);
  color: inherit;
  text-decoration: none;
}

.mfe-list-tile:hover {
  text-decoration: none;
}

.mfe-list-tile-clickable {
  cursor: pointer;
}

.mfe-list-tile-icon {
  display: inline-flex;
  align-items: center;
  color: var(--mfe-surface-primary);
  flex-shrink: 0;
}

.mfe-list-tile-content {
  flex: 1 1 auto;
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.mfe-list-tile-title {
  color: var(--mfe-surface-text-primary);
}

.mfe-list-tile-subtitle {
  color: var(--mfe-surface-text-secondary);
}

.mfe-list-tile-trailing {
  display: inline-flex;
  align-items: center;
  flex-shrink: 0;
}

.mfe-badge {
  display: inline-flex;
  align-items: center;
  padding: 4px var(--mfe-spacing-sm);
  border-radius: var(--mfe-radius-large);
  font-family: var(--mfe-typography-caption-font-family);
  font-size: var(--mfe-typography-caption-font-size);
  font-weight: 500;
  line-height: var(--mfe-typography-caption-line-height);
}

.mfe-divider {
  width: 100%;
  border: none;
  border-top: 1px solid var(--mfe-surface-border);
  margin: 0;
}

.mfe-spacer {
  flex-shrink: 0;
}

.mfe-boundary-fallback,
.mfe-capability-denied {
  display: flex;
  flex-direction: column;
  gap: var(--mfe-spacing-sm);
  padding: var(--mfe-spacing-md);
  border: 1px solid var(--mfe-surface-border);
  border-radius: var(--mfe-radius-medium);
  background-color: var(--mfe-surface-surface);
  color: var(--mfe-surface-error);
}
''';
