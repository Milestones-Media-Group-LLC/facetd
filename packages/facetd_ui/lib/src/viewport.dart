import 'package:meta/meta.dart';

/// Display orientation derived from viewport dimensions.
///
/// Squares (`height == width`) classify as [PortraitViewport], matching
/// Flutter's `Orientation.portrait` convention.
sealed class ViewportOrientation {
  const ViewportOrientation();
}

/// Portrait orientation (`height >= width`).
final class PortraitViewport extends ViewportOrientation {
  const PortraitViewport();
}

/// Landscape orientation (`width > height`).
final class LandscapeViewport extends ViewportOrientation {
  const LandscapeViewport();
}

/// Canonical responsive viewport tier ordered largest to smallest.
sealed class FacetdViewportClass {
  /// Orientation within this viewport tier.
  final ViewportOrientation orientation;

  const FacetdViewportClass(this.orientation);

  bool get isPortrait => orientation is PortraitViewport;
  bool get isLandscape => orientation is LandscapeViewport;
}

/// Ultrawide / large desktop tier (`width >= wideMinWidth`).
final class WideViewport extends FacetdViewportClass {
  const WideViewport([super.orientation = const LandscapeViewport()]);
}

/// Desktop tier (`desktopMinWidth <= width < wideMinWidth`).
final class DesktopViewport extends FacetdViewportClass {
  const DesktopViewport([super.orientation = const LandscapeViewport()]);
}

/// Tablet tier (`tabletMinWidth <= width < desktopMinWidth`).
final class TabletViewport extends FacetdViewportClass {
  const TabletViewport([super.orientation = const PortraitViewport()]);
}

/// Phone tier (`phoneMinWidth <= width < tabletMinWidth`).
final class PhoneViewport extends FacetdViewportClass {
  const PhoneViewport([super.orientation = const PortraitViewport()]);
}

/// Watch / ultra-compact tier (`width < phoneMinWidth`).
final class WatchViewport extends FacetdViewportClass {
  const WatchViewport([super.orientation = const PortraitViewport()]);
}

/// Immutable breakpoint thresholds for classifying viewport dimensions.
///
/// Landscape viewports in the tablet width range (`tabletMinWidth <= width <
/// desktopMinWidth`) whose height is at or below [phoneLandscapeMaxHeight]
/// stay in [PhoneViewport] with [LandscapeViewport] orientation so rotated
/// phones (e.g. `844×390`, `932×430`) retain phone layouts while tablets
/// (e.g. `1024×768`, `1133×744`) classify as [TabletViewport].
final class FacetdViewportBreakpoints {
  final double phoneMinWidth;
  final double tabletMinWidth;
  final double desktopMinWidth;
  final double wideMinWidth;
  final double phoneLandscapeMaxHeight;

  const FacetdViewportBreakpoints({
    this.phoneMinWidth = 300,
    this.tabletMinWidth = 600,
    this.desktopMinWidth = 1200,
    this.wideMinWidth = 1600,
    this.phoneLandscapeMaxHeight = 500,
  }) : assert(phoneMinWidth > 0),
       assert(tabletMinWidth > phoneMinWidth),
       assert(desktopMinWidth > tabletMinWidth),
       assert(wideMinWidth > desktopMinWidth),
       assert(phoneLandscapeMaxHeight > 0);

  /// Classifies [width] and [height] into a [FacetdViewportClass] with
  /// orientation.
  ///
  /// Rotated phones whose width enters the tablet band (`tabletMinWidth <=
  /// width < desktopMinWidth`) but whose height is at or below
  /// [phoneLandscapeMaxHeight] (default `500`, e.g. `844×390`, `932×430`)
  /// classify as `PhoneViewport(LandscapeViewport())` instead of
  /// [TabletViewport]. Tablets (e.g. `1024×768`, `1133×744`) exceed that
  /// height and classify as `TabletViewport(LandscapeViewport())`.
  FacetdViewportClass classify({
    required double width,
    required double height,
  }) {
    final orientation = height >= width
        ? const PortraitViewport()
        : const LandscapeViewport();
    if (width >= wideMinWidth) return WideViewport(orientation);
    if (width >= desktopMinWidth) return DesktopViewport(orientation);
    if (width >= tabletMinWidth) {
      if (orientation is LandscapeViewport &&
          height <= phoneLandscapeMaxHeight) {
        return const PhoneViewport(LandscapeViewport());
      }
      return TabletViewport(orientation);
    }
    if (width >= phoneMinWidth) return PhoneViewport(orientation);
    return WatchViewport(orientation);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FacetdViewportBreakpoints &&
          phoneMinWidth == other.phoneMinWidth &&
          tabletMinWidth == other.tabletMinWidth &&
          desktopMinWidth == other.desktopMinWidth &&
          wideMinWidth == other.wideMinWidth &&
          phoneLandscapeMaxHeight == other.phoneLandscapeMaxHeight;

  @override
  int get hashCode => Object.hash(
    phoneMinWidth,
    tabletMinWidth,
    desktopMinWidth,
    wideMinWidth,
    phoneLandscapeMaxHeight,
  );
}

/// Content slot for a single viewport tier: either unified across orientations
/// or split into optional [portrait] and [landscape] builders.
sealed class FacetdViewportSlot<T> {
  const FacetdViewportSlot();

  /// Builds the same content for both orientations in this tier.
  factory FacetdViewportSlot.all(T Function() builder) = UnifiedViewportSlot<T>;

  /// Builds orientation-specific content within this tier.
  factory FacetdViewportSlot.oriented({
    T Function()? portrait,
    T Function()? landscape,
  }) = OrientedViewportSlot<T>;

  /// Whether this slot contains no builders for either orientation.
  bool get isEmpty => switch (this) {
    UnifiedViewportSlot<T>() => false,
    OrientedViewportSlot<T>(:final portrait, :final landscape) =>
      portrait == null && landscape == null,
  };

  /// Resolves this slot for [orientation], preferring the matching orientation
  /// and falling back to the opposite orientation when only one is supplied.
  T? resolve(ViewportOrientation orientation) => switch (this) {
    UnifiedViewportSlot<T>(:final builder) => builder(),
    OrientedViewportSlot<T>(:final portrait, :final landscape) =>
      switch (orientation) {
        PortraitViewport() => portrait?.call() ?? landscape?.call(),
        LandscapeViewport() => landscape?.call() ?? portrait?.call(),
      },
  };
}

/// Single builder covering both orientations of a viewport tier.
final class UnifiedViewportSlot<T> extends FacetdViewportSlot<T> {
  final T Function() builder;
  const UnifiedViewportSlot(this.builder);
}

/// Optional orientation-specific builders within a viewport tier.
final class OrientedViewportSlot<T> extends FacetdViewportSlot<T> {
  final T Function()? portrait;
  final T Function()? landscape;
  const OrientedViewportSlot({this.portrait, this.landscape});
}

/// Immutable fluent builder for GetX-style viewport resolution:
///
/// ```dart
/// const FacetdViewportBuilder<String>()
///   .wide(landscape: () => 'wide-land', portrait: () => 'wide-port')
///   .desktop(all: () => 'desktop')
///   .tablet(portrait: () => 'tablet-port')
///   .phone(all: () => 'phone')
///   .watch(all: () => 'watch')
///   .resolve(viewport, orElse: () => 'fallback');
/// ```
///
/// Fallback order for any missing tier or orientation:
/// exact tier (exact orientation → other orientation) → upward tiers toward
/// [WideViewport] → downward tiers toward [WatchViewport] → `orElse`.
final class FacetdViewportBuilder<T> {
  final FacetdViewportSlot<T>? wideSlot;
  final FacetdViewportSlot<T>? desktopSlot;
  final FacetdViewportSlot<T>? tabletSlot;
  final FacetdViewportSlot<T>? phoneSlot;
  final FacetdViewportSlot<T>? watchSlot;

  const FacetdViewportBuilder({
    this.wideSlot,
    this.desktopSlot,
    this.tabletSlot,
    this.phoneSlot,
    this.watchSlot,
  });

  /// Configures the [WideViewport] tier.
  FacetdViewportBuilder<T> wide({
    T Function()? all,
    T Function()? portrait,
    T Function()? landscape,
  }) => _copyWith(
    wideSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Configures the [DesktopViewport] tier.
  FacetdViewportBuilder<T> desktop({
    T Function()? all,
    T Function()? portrait,
    T Function()? landscape,
  }) => _copyWith(
    desktopSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Configures the [TabletViewport] tier.
  FacetdViewportBuilder<T> tablet({
    T Function()? all,
    T Function()? portrait,
    T Function()? landscape,
  }) => _copyWith(
    tabletSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Configures the [PhoneViewport] tier.
  FacetdViewportBuilder<T> phone({
    T Function()? all,
    T Function()? portrait,
    T Function()? landscape,
  }) => _copyWith(
    phoneSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Configures the [WatchViewport] tier.
  FacetdViewportBuilder<T> watch({
    T Function()? all,
    T Function()? portrait,
    T Function()? landscape,
  }) => _copyWith(
    watchSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Resolves the best matching non-empty slot for [viewport], or `null` when
  /// no tier defines a builder.
  FacetdViewportSlot<T>? resolveSlot(FacetdViewportClass viewport) {
    for (final slot in _fallbackSlotsFor(viewport)) {
      if (slot != null && !slot.isEmpty) return slot;
    }
    return null;
  }

  /// Resolves the best matching value for [viewport], or `null` when no tier
  /// is defined.
  T? resolveOrNull(FacetdViewportClass viewport) =>
      resolveSlot(viewport)?.resolve(viewport.orientation);

  /// Resolves the best matching value for [viewport], falling back to [orElse].
  T resolve(FacetdViewportClass viewport, {required T Function() orElse}) =>
      resolveOrNull(viewport) ?? orElse();

  List<FacetdViewportSlot<T>?> _fallbackSlotsFor(FacetdViewportClass viewport) {
    return switch (viewport) {
      WideViewport() => <FacetdViewportSlot<T>?>[
        wideSlot,
        desktopSlot,
        tabletSlot,
        phoneSlot,
        watchSlot,
      ],
      DesktopViewport() => <FacetdViewportSlot<T>?>[
        desktopSlot,
        wideSlot,
        tabletSlot,
        phoneSlot,
        watchSlot,
      ],
      TabletViewport() => <FacetdViewportSlot<T>?>[
        tabletSlot,
        desktopSlot,
        wideSlot,
        phoneSlot,
        watchSlot,
      ],
      PhoneViewport() => <FacetdViewportSlot<T>?>[
        phoneSlot,
        tabletSlot,
        desktopSlot,
        wideSlot,
        watchSlot,
      ],
      WatchViewport() => <FacetdViewportSlot<T>?>[
        watchSlot,
        phoneSlot,
        tabletSlot,
        desktopSlot,
        wideSlot,
      ],
    };
  }

  FacetdViewportBuilder<T> _copyWith({
    FacetdViewportSlot<T>? wideSlot,
    FacetdViewportSlot<T>? desktopSlot,
    FacetdViewportSlot<T>? tabletSlot,
    FacetdViewportSlot<T>? phoneSlot,
    FacetdViewportSlot<T>? watchSlot,
  }) => FacetdViewportBuilder<T>(
    wideSlot: wideSlot ?? this.wideSlot,
    desktopSlot: desktopSlot ?? this.desktopSlot,
    tabletSlot: tabletSlot ?? this.tabletSlot,
    phoneSlot: phoneSlot ?? this.phoneSlot,
    watchSlot: watchSlot ?? this.watchSlot,
  );
}

/// Validates and constructs a [FacetdViewportSlot] from builder arguments.
@internal
FacetdViewportSlot<T> makeViewportSlot<T>({
  T Function()? all,
  T Function()? portrait,
  T Function()? landscape,
}) {
  assert(
    all == null || (portrait == null && landscape == null),
    'Specify either `all` or `portrait`/`landscape`, not both.',
  );
  assert(
    all != null || portrait != null || landscape != null,
    'Specify at least one builder (`all`, `portrait`, or `landscape`).',
  );
  if (all != null) return UnifiedViewportSlot<T>(all);
  return OrientedViewportSlot<T>(portrait: portrait, landscape: landscape);
}
