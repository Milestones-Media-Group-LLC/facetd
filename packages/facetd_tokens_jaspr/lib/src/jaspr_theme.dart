import '../tokens/default.css_tokens.g.dart';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// Exposes [FacetdCssDesignTokens] (and optional dark tokens) to a Jaspr subtree.
class FacetdJasprThemeProvider extends InheritedComponent {
  final FacetdCssDesignTokens tokens;
  final FacetdCssDesignTokens? darkTokens;
  final bool dark;

  const FacetdJasprThemeProvider({
    super.key,
    required this.tokens,
    this.darkTokens,
    this.dark = false,
    required super.child,
  });

  /// Returns the nearest [FacetdCssDesignTokens], or `null` when none is mounted.
  static FacetdCssDesignTokens? maybeOf(BuildContext context) {
    final provider = context
        .dependOnInheritedComponentOfExactType<FacetdJasprThemeProvider>();
    if (provider == null) return null;
    if (provider.dark) {
      return provider.darkTokens ?? FacetdCssDesignTokens.dark();
    }
    return provider.tokens;
  }

  /// Returns the nearest [FacetdCssDesignTokens], defaulting to
  /// [FacetdCssDesignTokens.baseline].
  static FacetdCssDesignTokens of(BuildContext context) =>
      maybeOf(context) ?? FacetdCssDesignTokens.baseline();

  @override
  bool updateShouldNotify(FacetdJasprThemeProvider oldComponent) =>
      oldComponent.tokens != tokens ||
      oldComponent.darkTokens != darkTokens ||
      oldComponent.dark != dark;
}

/// Convenience getter for tokenized CSS metadata inside Jaspr build methods.
extension FacetdJasprTokensContext on BuildContext {
  FacetdCssDesignTokens get cssTokens => FacetdJasprThemeProvider.of(this);
}

/// Builds the full CSS stylesheet (W3C DTCG custom properties plus Material 3
/// layout, surface, typography, input, button, card, and tile rules) shared by
/// Jaspr MFEs and hosts.
String facetdUiStylesheet({
  FacetdCssDesignTokens? light,
  FacetdCssDesignTokens? dark,
}) {
  final resolvedLight = light ?? FacetdCssDesignTokens.baseline();
  final resolvedDark = dark ?? FacetdCssDesignTokens.dark();
  final buffer = StringBuffer()
    ..writeln(resolvedLight.toCssStylesheet(darkTokens: resolvedDark))
    ..writeln(_facetdComponentCss);
  return buffer.toString();
}

final RegExp _closingStyleTagPattern = RegExp(
  r'</(?=style)',
  caseSensitive: false,
);

/// Defense-in-depth neutralization of any case-insensitive `</style` sequence
/// so no stylesheet payload can break out of an inline `<style>` element.
String _neutralizeInlineStyleBreakout(String css) =>
    css.replaceAll(_closingStyleTagPattern, r'<\/');

/// Renders an inline `<style>` element containing [facetdUiStylesheet].
Component facetdUiStyleElement({
  FacetdCssDesignTokens? light,
  FacetdCssDesignTokens? dark,
  Key? key,
}) {
  return Component.element(
    tag: 'style',
    key: key,
    children: <Component>[
      RawText(
        _neutralizeInlineStyleBreakout(
          facetdUiStylesheet(light: light, dark: dark),
        ),
      ),
    ],
  );
}

const String _facetdComponentCss = '''
*, *::before, *::after {
  box-sizing: border-box;
}

html, body {
  margin: 0;
  padding: 0;
  background-color: var(--facetd-surface-background);
  color: var(--facetd-surface-text-primary);
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  font-weight: var(--facetd-typography-body-md-font-weight);
  line-height: var(--facetd-typography-body-md-line-height);
  -webkit-font-smoothing: antialiased;
}

.facetd-skip-link {
  position: absolute;
  left: -9999px;
  top: 0;
  z-index: 1000;
  padding: var(--facetd-spacing-sm) var(--facetd-spacing-md);
  background-color: var(--facetd-surface-primary);
  color: var(--facetd-surface-on-primary);
  text-decoration: none;
  border-radius: var(--facetd-radius-small);
}

.facetd-skip-link:focus,
.facetd-skip-link:focus-visible {
  left: var(--facetd-spacing-sm);
  top: var(--facetd-spacing-sm);
}

.facetd-scaffold {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  color: var(--facetd-surface-text-primary);
}

.facetd-app-bar {
  min-height: 56px;
  display: flex;
  align-items: center;
  gap: var(--facetd-spacing-sm);
  padding: 0 var(--facetd-spacing-md);
  background-color: var(--facetd-surface-surface);
  color: var(--facetd-surface-text-primary);
  border-bottom: 1px solid var(--facetd-surface-border);
}

.facetd-app-bar-back {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  padding: 0;
  border: none;
  border-radius: 9999px;
  background-color: transparent;
  color: var(--facetd-surface-text-primary);
  cursor: pointer;
}

.facetd-app-bar-back:hover {
  opacity: 0.8;
}

.facetd-app-bar-title {
  flex: 1 1 auto;
  margin: 0;
  color: var(--facetd-surface-text-primary);
}

.facetd-app-bar-actions {
  display: flex;
  align-items: center;
  gap: var(--facetd-spacing-sm);
}

.facetd-scaffold-body {
  flex: 1 1 auto;
  display: flex;
  flex-direction: column;
}

.facetd-centered {
  width: 100%;
  flex: 1 1 auto;
  display: flex;
  align-items: center;
  justify-content: center;
}

.facetd-constrained {
  width: 100%;
}

.facetd-column {
  display: flex;
  flex-direction: column;
}

.facetd-column-scroll {
  overflow-y: auto;
}

.facetd-row {
  display: flex;
  flex-direction: row;
}

.facetd-card {
  display: block;
}

.facetd-card-bordered {
  border: 1px solid var(--facetd-surface-border);
}

.facetd-elevation-none {
  box-shadow: var(--facetd-elevation-none);
}

.facetd-elevation-low {
  box-shadow: var(--facetd-elevation-low);
}

.facetd-elevation-medium {
  box-shadow: var(--facetd-elevation-medium);
}

.facetd-elevation-high {
  box-shadow: var(--facetd-elevation-high);
}

.facetd-type-heading-lg {
  margin: 0;
  font-family: var(--facetd-typography-heading-lg-font-family);
  font-size: var(--facetd-typography-heading-lg-font-size);
  font-weight: var(--facetd-typography-heading-lg-font-weight);
  line-height: var(--facetd-typography-heading-lg-line-height);
  letter-spacing: var(--facetd-typography-heading-lg-letter-spacing, normal);
}

.facetd-type-heading-md {
  margin: 0;
  font-family: var(--facetd-typography-heading-md-font-family);
  font-size: var(--facetd-typography-heading-md-font-size);
  font-weight: var(--facetd-typography-heading-md-font-weight);
  line-height: var(--facetd-typography-heading-md-line-height);
  letter-spacing: var(--facetd-typography-heading-md-letter-spacing, normal);
}

.facetd-type-body-md {
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  font-weight: var(--facetd-typography-body-md-font-weight);
  line-height: var(--facetd-typography-body-md-line-height);
  letter-spacing: var(--facetd-typography-body-md-letter-spacing, normal);
}

.facetd-type-caption {
  font-family: var(--facetd-typography-caption-font-family);
  font-size: var(--facetd-typography-caption-font-size);
  font-weight: var(--facetd-typography-caption-font-weight);
  line-height: var(--facetd-typography-caption-line-height);
  letter-spacing: var(--facetd-typography-caption-letter-spacing, normal);
}

.facetd-field {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.facetd-field-label {
  font-family: var(--facetd-typography-caption-font-family);
  font-size: var(--facetd-typography-caption-font-size);
  font-weight: var(--facetd-typography-caption-font-weight);
  line-height: var(--facetd-typography-caption-line-height);
  color: var(--facetd-surface-text-secondary);
}

.facetd-field-form {
  margin: 0;
  padding: 0;
}

.facetd-field-input {
  width: 100%;
  padding: 14px 12px;
  border: 1px solid var(--facetd-surface-border);
  border-radius: var(--facetd-radius-small);
  background-color: var(--facetd-surface-surface);
  color: var(--facetd-surface-text-primary);
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  line-height: var(--facetd-typography-body-md-line-height);
  transition: border-color var(--facetd-motion-fast) ease;
}

.facetd-field-input:focus {
  border-color: var(--facetd-surface-primary);
  border-width: 2px;
  padding: 13px 11px;
}

.facetd-field--error .facetd-field-input {
  border-color: var(--facetd-surface-error);
}

.facetd-field--error .facetd-field-label {
  color: var(--facetd-surface-error);
}

.facetd-field-error {
  font-family: var(--facetd-typography-caption-font-family);
  font-size: var(--facetd-typography-caption-font-size);
  font-weight: var(--facetd-typography-caption-font-weight);
  line-height: var(--facetd-typography-caption-line-height);
  color: var(--facetd-surface-error);
}

.facetd-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: var(--facetd-spacing-sm);
  min-width: 64px;
  min-height: 48px;
  padding: 0 var(--facetd-spacing-md);
  border-radius: var(--facetd-radius-medium);
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  font-weight: 500;
  line-height: var(--facetd-typography-body-md-line-height);
  text-decoration: none;
  cursor: pointer;
  transition: opacity var(--facetd-motion-fast) ease;
}

.facetd-btn:hover:not(:disabled) {
  opacity: 0.92;
  text-decoration: none;
}

.facetd-btn:disabled {
  opacity: 0.48;
  cursor: not-allowed;
}

.facetd-btn-filled {
  background-color: var(--facetd-surface-primary);
  color: var(--facetd-surface-on-primary);
  border: none;
}

.facetd-btn-outlined {
  background-color: transparent;
  color: var(--facetd-surface-primary);
  border: 1px solid var(--facetd-surface-border);
}

.facetd-btn-text {
  background-color: transparent;
  color: var(--facetd-surface-primary);
  border: none;
}

.facetd-list-tile {
  display: flex;
  align-items: center;
  gap: var(--facetd-spacing-md);
  min-height: 48px;
  padding: var(--facetd-spacing-sm) var(--facetd-spacing-md);
  color: inherit;
  text-decoration: none;
}

button.facetd-list-tile {
  width: 100%;
  border: none;
  background: transparent;
  text-align: left;
  font: inherit;
}

.facetd-list-tile:hover {
  text-decoration: none;
}

.facetd-list-tile-clickable {
  cursor: pointer;
}

.facetd-list-tile-icon {
  display: inline-flex;
  align-items: center;
  color: var(--facetd-surface-primary);
  flex-shrink: 0;
}

.facetd-list-tile-content {
  flex: 1 1 auto;
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.facetd-list-tile-title {
  color: var(--facetd-surface-text-primary);
}

.facetd-list-tile-subtitle {
  color: var(--facetd-surface-text-secondary);
}

.facetd-list-tile-trailing {
  display: inline-flex;
  align-items: center;
  flex-shrink: 0;
}

.facetd-badge {
  display: inline-flex;
  align-items: center;
  padding: 4px var(--facetd-spacing-sm);
  border-radius: var(--facetd-radius-large);
  font-family: var(--facetd-typography-caption-font-family);
  font-size: var(--facetd-typography-caption-font-size);
  font-weight: 500;
  line-height: var(--facetd-typography-caption-line-height);
}

.facetd-divider {
  width: 100%;
  border: none;
  border-top: 1px solid var(--facetd-surface-border);
  margin: 0;
}

.facetd-spacer {
  flex-shrink: 0;
}

.facetd-link {
  color: var(--facetd-surface-primary);
  text-decoration: underline;
  text-underline-offset: 2px;
  cursor: pointer;
}

.facetd-link:hover {
  text-decoration: underline;
}

.facetd-chip {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  padding: 6px var(--facetd-spacing-sm);
  border: 1px solid var(--facetd-surface-border);
  border-radius: var(--facetd-radius-large);
  background-color: var(--facetd-surface-surface);
  color: var(--facetd-surface-text-primary);
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  line-height: var(--facetd-typography-body-md-line-height);
  text-decoration: none;
  cursor: pointer;
  transition: opacity var(--facetd-motion-fast) ease;
}

.facetd-chip:disabled {
  opacity: 0.48;
  cursor: not-allowed;
}

.facetd-chip--selected {
  background-color: var(--facetd-surface-primary);
  color: var(--facetd-surface-on-primary);
  border-color: var(--facetd-surface-primary);
}

.facetd-segmented {
  display: inline-flex;
  align-items: stretch;
  border: 1px solid var(--facetd-surface-border);
  border-radius: var(--facetd-radius-medium);
  overflow: hidden;
  background-color: var(--facetd-surface-surface);
}

.facetd-segmented-item {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: var(--facetd-spacing-sm);
  padding: 6px var(--facetd-spacing-md);
  border: none;
  border-right: 1px solid var(--facetd-surface-border);
  background-color: transparent;
  color: var(--facetd-surface-text-primary);
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  line-height: var(--facetd-typography-body-md-line-height);
  cursor: pointer;
  transition: background-color var(--facetd-motion-fast) ease, color var(--facetd-motion-fast) ease;
}

.facetd-segmented-item:last-child {
  border-right: none;
}

.facetd-segmented-item:hover:not(:disabled) {
  opacity: 0.92;
}

.facetd-segmented-item:disabled {
  color: var(--facetd-surface-text-secondary);
  opacity: 0.48;
  cursor: not-allowed;
}

.facetd-segmented-item--selected {
  background-color: var(--facetd-surface-primary);
  color: var(--facetd-surface-on-primary);
}

.facetd-select-field {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.facetd-select {
  width: 100%;
  padding: 10px 12px;
  border: 1px solid var(--facetd-surface-border);
  border-radius: var(--facetd-radius-small);
  background-color: var(--facetd-surface-surface);
  color: var(--facetd-surface-text-primary);
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  line-height: var(--facetd-typography-body-md-line-height);
  cursor: pointer;
  transition: border-color var(--facetd-motion-fast) ease;
}

.facetd-select:focus {
  border-color: var(--facetd-surface-primary);
  border-width: 2px;
  padding: 9px 11px;
}

.facetd-select:disabled {
  color: var(--facetd-surface-text-secondary);
  opacity: 0.48;
  cursor: not-allowed;
}

.facetd-switch {
  display: inline-flex;
  align-items: center;
  gap: var(--facetd-spacing-sm);
  cursor: pointer;
  user-select: none;
}

.facetd-switch--disabled {
  cursor: not-allowed;
  opacity: 0.48;
}

.facetd-switch-input {
  position: absolute;
  opacity: 0;
  width: 1px;
  height: 1px;
  margin: 0;
  pointer-events: none;
}

.facetd-switch-track {
  position: relative;
  display: inline-flex;
  align-items: center;
  flex-shrink: 0;
  width: 44px;
  height: 24px;
  border: 1px solid var(--facetd-surface-border);
  border-radius: 9999px;
  background-color: var(--facetd-surface-surface);
  transition: background-color var(--facetd-motion-fast) ease, border-color var(--facetd-motion-fast) ease;
}

.facetd-switch-track::after {
  content: '';
  position: absolute;
  left: 3px;
  width: 16px;
  height: 16px;
  border-radius: 9999px;
  background-color: var(--facetd-surface-text-secondary);
  transition: transform var(--facetd-motion-fast) ease, background-color var(--facetd-motion-fast) ease;
}

.facetd-switch-input:checked + .facetd-switch-track {
  background-color: var(--facetd-surface-primary);
  border-color: var(--facetd-surface-primary);
}

.facetd-switch-input:checked + .facetd-switch-track::after {
  transform: translateX(20px);
  background-color: var(--facetd-surface-on-primary);
}

.facetd-switch-label {
  font-family: var(--facetd-typography-body-md-font-family);
  font-size: var(--facetd-typography-body-md-font-size);
  line-height: var(--facetd-typography-body-md-line-height);
  color: var(--facetd-surface-text-primary);
}

.facetd-switch--disabled .facetd-switch-label {
  color: var(--facetd-surface-text-secondary);
}

.facetd-btn:focus-visible,
.facetd-link:focus-visible,
.facetd-chip:focus-visible,
.facetd-segmented-item:focus-visible,
.facetd-select:focus-visible,
.facetd-switch-input:focus-visible + .facetd-switch-track,
.facetd-list-tile-clickable:focus-visible,
.facetd-app-bar-back:focus-visible,
.facetd-field-input:focus-visible {
  outline: 2px solid var(--facetd-surface-primary);
  outline-offset: 2px;
}

@media (forced-colors: active) {
  .facetd-btn:focus-visible,
  .facetd-link:focus-visible,
  .facetd-chip:focus-visible,
  .facetd-segmented-item:focus-visible,
  .facetd-select:focus-visible,
  .facetd-switch-input:focus-visible + .facetd-switch-track,
  .facetd-list-tile-clickable:focus-visible,
  .facetd-app-bar-back:focus-visible,
  .facetd-field-input:focus-visible {
    outline: 2px solid Highlight;
    outline-offset: 2px;
  }
}

.facetd-image {
  display: block;
  max-width: 100%;
  height: auto;
}

.facetd-form {
  margin: 0;
  padding: 0;
  width: 100%;
}

.facetd-wrap {
  display: flex;
  flex-wrap: wrap;
}

.facetd-video {
  display: block;
  width: 100%;
  max-width: 100%;
  background-color: var(--facetd-surface-surface);
  border-radius: var(--facetd-radius-medium);
}

.facetd-audio {
  display: block;
  width: 100%;
}

.facetd-boundary-fallback,
.facetd-capability-denied {
  display: flex;
  flex-direction: column;
  gap: var(--facetd-spacing-sm);
  padding: var(--facetd-spacing-md);
  border: 1px solid var(--facetd-surface-border);
  border-radius: var(--facetd-radius-medium);
  background-color: var(--facetd-surface-surface);
  color: var(--facetd-surface-error);
}

.facetd-vp-watch,
.facetd-vp-phone,
.facetd-vp-tablet,
.facetd-vp-desktop,
.facetd-vp-wide {
  display: none;
}

@media (max-width: 299.98px) {
  .facetd-vp-watch {
    display: contents;
  }
}

@media (min-width: 300px) and (max-width: 599.98px) {
  .facetd-vp-phone {
    display: contents;
  }
}

@media (min-width: 600px) and (max-width: 1199.98px) {
  .facetd-vp-tablet {
    display: contents;
  }
}

@media (min-width: 1200px) and (max-width: 1599.98px) {
  .facetd-vp-desktop {
    display: contents;
  }
}

@media (min-width: 1600px) {
  .facetd-vp-wide {
    display: contents;
  }
}

@media (orientation: landscape) {
  .facetd-vp--portrait {
    display: none;
  }
}

@media (orientation: portrait) {
  .facetd-vp--landscape {
    display: none;
  }
}
''';
