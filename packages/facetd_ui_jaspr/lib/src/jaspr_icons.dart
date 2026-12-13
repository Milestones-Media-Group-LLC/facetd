import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:facetd_ui/facetd_ui.dart';

/// Renders a pure-Dart [FacetdIcon] as a 24x24 inline Material SVG icon matching
/// Flutter's built-in `Icons.*` glyphs.
Component renderJasprIcon(
  FacetdIcon icon, {
  double size = 20,
  String? classes,
  Styles? styles,
}) {
  return svg(
    <Component>[path(const <Component>[], d: _svgPathFor(icon))],
    viewBox: '0 0 24 24',
    width: Unit.pixels(size),
    height: Unit.pixels(size),
    classes: classes,
    styles: styles,
    attributes: const <String, String>{
      'fill': 'currentColor',
      'aria-hidden': 'true',
      'focusable': 'false',
    },
  );
}

String _svgPathFor(FacetdIcon icon) => switch (icon) {
  FacetdIcon.checkCircleOutline =>
    'M16.59 7.58L10 14.17l-3.59-3.58L5 12l5 5 8-8zM12 2C6.48 2 2 6.48 2 12s4.48 '
        '10 10 10 10-4.48 10-10S17.52 2 12 2zm0 18c-4.42 0-8-3.58-8-8s3.58-8 '
        '8-8 8 3.58 8 8-3.58 8-8 8z',
  FacetdIcon.add => 'M19 13h-6v6h-2v-6H5v-2h6V5h2v6h6v2z',
  FacetdIcon.arrowBack =>
    'M20 11H7.83l5.59-5.59L12 4l-8 8 8 8 1.41-1.41L7.83 13H20v-2z',
  FacetdIcon.warning => 'M1 21h22L12 2 1 21zm12-3h-2v-2h2v2zm0-4h-2v-4h2v4z',
  FacetdIcon.error =>
    'M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm1 '
        '15h-2v-2h2v2zm0-4h-2V7h2v6z',
  FacetdIcon.refresh =>
    'M17.65 6.35A7.958 7.958 0 0012 4c-4.42 0-7.99 3.58-7.99 8s3.57 8 7.99 '
        '8c3.73 0 6.84-2.55 7.73-6h-2.08A5.99 5.99 0 0112 18c-3.31 0-6-2.69-6-6'
        's2.69-6 6-6c1.66 0 3.14.69 4.22 1.78L13 11h7V4l-2.35 2.35z',
  FacetdIcon.chevronRight => 'M10 6L8.59 7.41 13.17 12l-4.58 4.59L10 18l6-6z',
  FacetdIcon.info =>
    'M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm1 '
        '15h-2v-6h2v6zm0-8h-2V7h2v2z',
  FacetdIcon.close =>
    'M19 6.41L17.59 5 12 10.59 6.41 5 5 6.41 10.59 12 5 17.59 6.41 19 12 '
        '13.41 17.59 19 19 17.59 13.41 12z',
  FacetdIcon.taskAlt =>
    'M22 5.18L10.59 16.6l-4.24-4.24 1.41-1.41 2.83 2.83 10-10L22 5.18zm-2.21 '
        '5.04c.13.57.21 1.17.21 1.78 0 4.42-3.58 8-8 8s-8-3.58-8-8 3.58-8 8-8'
        'c1.58 0 3.04.46 4.28 1.25l1.44-1.44A9.9 9.9 0 0012 2C6.48 2 2 6.48 2 '
        '12s4.48 10 10 10 10-4.48 10-10c0-1.19-.22-2.33-.6-3.39l-1.61 1.61z',
};
