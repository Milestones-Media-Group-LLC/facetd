import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Localized strings for Facetd runtime surfaces ([MicroBoundary],
/// [FacetdRetryPage], [CapabilityDeniedPage], and default error/route pages).
///
/// Register [FacetdLocalizations.delegate] in `MaterialApp.localizationsDelegates`
/// or provide a custom subclass delegate to override copy for other locales.
/// When no delegate is registered, [FacetdLocalizations.of] falls back to the
/// default English strings.
class FacetdLocalizations {
  const FacetdLocalizations();

  static const LocalizationsDelegate<FacetdLocalizations> delegate =
      _FacetdLocalizationsDelegate();

  static FacetdLocalizations of(BuildContext context) {
    return Localizations.of<FacetdLocalizations>(
          context,
          FacetdLocalizations,
        ) ??
        const FacetdLocalizations();
  }

  String get faultTitle => 'This section stopped working';

  String get faultBody => 'Retry it, or keep using the rest of the app.';

  String get faultRetriesExhausted =>
      'This section could not recover after multiple attempts.';

  String get retryLabel => 'Retry';

  String get retryNowLabel => 'Retry now';

  String get goBackLabel => 'Go back';

  String get dismissLabel => 'Dismiss';

  String loadFailedTitle([String? mfeId]) {
    if (mfeId != null && mfeId.isNotEmpty) {
      return "Couldn't load $mfeId";
    }
    return "Couldn't load this page";
  }

  String get loadFailedBody => 'Check your connection, then try again.';

  String get retryingLabel => 'Retrying…';

  String retryingInLabel(Duration remaining) {
    final seconds = remaining.inSeconds;
    if (seconds >= 1) {
      return 'Retrying in ${seconds}s…';
    }
    return retryingLabel;
  }

  String get accessDeniedTitle => 'Access denied';

  String get accessDeniedBody =>
      'You do not have permission to view this section.';

  String accessDeniedDebugDetails(List<String> capabilities) =>
      'Access denied: ${capabilities.join(', ')}';

  String get routeBlockedTitle => 'Route blocked';

  String routeBlockedMessage(String? route) {
    if (route == null || route.isEmpty) {
      return 'Navigation was rejected by a route guard.';
    }
    return 'Navigation to "$route" was rejected by a route guard.';
  }

  String get routeNotFoundTitle => 'Route not found';

  String routeNotFoundMessage(String? route) {
    if (route == null || route.isEmpty) {
      return 'No MicroFrontend route matches this location.';
    }
    return 'No MicroFrontend route matches "$route".';
  }

  String get incompatibleVersionTitle => 'This page needs an update';

  String get incompatibleVersionBody =>
      "This version of the app can't open it yet.";

  String get routeLoadedAnnouncement => 'Content loaded';

  String get bundlesPanelEmpty => 'No MFE load activity yet.';
}

final class _FacetdLocalizationsDelegate
    extends LocalizationsDelegate<FacetdLocalizations> {
  const _FacetdLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<FacetdLocalizations> load(Locale locale) =>
      SynchronousFuture<FacetdLocalizations>(const FacetdLocalizations());

  @override
  bool shouldReload(_FacetdLocalizationsDelegate old) => false;
}
