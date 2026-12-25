import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:facetd_ui_flutter/facetd_ui_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapWithTokens(Widget child, {Size mediaSize = const Size(800, 600)}) {
  return MediaQuery(
    data: MediaQueryData(size: mediaSize),
    child: MaterialApp(
      theme: ThemeData(
        extensions: <ThemeExtension<dynamic>>[FacetdDesignTokens.baseline()],
      ),
      home: Scaffold(body: child),
    ),
  );
}

void _setViewSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets(
    'FacetdViewportWidget classifies constrained box across tiers and orientation',
    (tester) async {
      _setViewSize(tester, const Size(2000, 2000));
      Future<void> pumpSize(
        double width,
        double height,
        String expected,
      ) async {
        await tester.pumpWidget(
          _wrapWithTokens(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: FacetdViewportWidget(
                  builder: (context, viewport) => Text(
                    const FacetdViewportBuilder<String>()
                        .wide(
                          portrait: () => 'wide-p',
                          landscape: () => 'wide-l',
                        )
                        .desktop(all: () => 'desktop')
                        .tablet(
                          portrait: () => 'tablet-p',
                          landscape: () => 'tablet-l',
                        )
                        .phone(all: () => 'phone')
                        .watch(all: () => 'watch')
                        .resolve(viewport, orElse: () => 'none'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text(expected), findsOneWidget);
      }

      await pumpSize(280, 320, 'watch');
      await pumpSize(390, 844, 'phone');
      await pumpSize(768, 1024, 'tablet-p');
      await pumpSize(1024, 768, 'tablet-l');
      await pumpSize(1280, 800, 'desktop');
      await pumpSize(1700, 900, 'wide-l');
      await pumpSize(1600, 1800, 'wide-p');
    },
  );

  testWidgets(
    'FacetdViewportWidget routes short landscape phones to phone(landscape:) and tablets to tablet(landscape:)',
    (tester) async {
      _setViewSize(tester, const Size(1400, 1000));
      Future<void> pumpSize(Size size, String expected) async {
        await tester.pumpWidget(
          _wrapWithTokens(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: FacetdViewportWidget(
                  builder: (context, viewport) => Text(
                    const FacetdViewportBuilder<String>()
                        .tablet(
                          portrait: () => 'tablet-p',
                          landscape: () => 'tablet-l',
                        )
                        .phone(
                          portrait: () => 'phone-p',
                          landscape: () => 'phone-l',
                        )
                        .resolve(viewport, orElse: () => 'none'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text(expected), findsOneWidget);
      }

      await pumpSize(const Size(844, 390), 'phone-l');
      await pumpSize(const Size(1024, 768), 'tablet-l');
    },
  );

  testWidgets(
    'renderFacetdNodeToFlutter renders FacetdViewportNode and uses MediaQuery fallback for unbounded axes',
    (tester) async {
      final node = FacetdViewportNode(
        desktopSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Desktop Node'),
        ),
        phoneSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Phone Node'),
        ),
      );

      _setViewSize(tester, const Size(1280, 720));
      await tester.pumpWidget(
        _wrapWithTokens(
          Builder(
            builder: (context) => SingleChildScrollView(
              child: renderFacetdNodeToFlutter(context, node),
            ),
          ),
          mediaSize: const Size(1280, 720),
        ),
      );
      expect(find.text('Desktop Node'), findsOneWidget);

      _setViewSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithTokens(
          Builder(
            builder: (context) => SingleChildScrollView(
              child: renderFacetdNodeToFlutter(context, node),
            ),
          ),
          mediaSize: const Size(390, 844),
        ),
      );
      expect(find.text('Phone Node'), findsOneWidget);
    },
  );

  testWidgets('BuildContext.viewportOf classifies MediaQuery.sizeOf', (
    tester,
  ) async {
    late FacetdViewportClass captured;
    await tester.pumpWidget(
      _wrapWithTokens(
        Builder(
          builder: (context) {
            captured = context.viewportOf();
            return const SizedBox.shrink();
          },
        ),
        mediaSize: const Size(1680, 1050),
      ),
    );
    expect(captured, isA<WideViewport>());
    expect(captured.isLandscape, isTrue);
  });

  testWidgets(
    'renderFacetdNodeToFlutter renders empty FacetdViewportNode as SizedBox.shrink',
    (tester) async {
      await tester.pumpWidget(
        _wrapWithTokens(
          Builder(
            builder: (context) =>
                renderFacetdNodeToFlutter(context, const FacetdViewportNode()),
          ),
        ),
      );

      final sizedBox = tester.widget<SizedBox>(
        find.descendant(
          of: find.byType(FacetdViewportWidget),
          matching: find.byType(SizedBox),
        ),
      );
      expect(sizedBox.width, 0.0);
      expect(sizedBox.height, 0.0);
    },
  );

  testWidgets(
    'custom FacetdViewportBreakpoints apply across widget, context, and node APIs',
    (tester) async {
      _setViewSize(tester, const Size(1600, 1200));
      const customBreakpoints = FacetdViewportBreakpoints(
        phoneMinWidth: 320,
        tabletMinWidth: 768,
        desktopMinWidth: 1024,
        wideMinWidth: 1440,
      );

      Future<void> pumpWidgetSize(double width, double height) async {
        await tester.pumpWidget(
          _wrapWithTokens(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: FacetdViewportWidget(
                  breakpoints: customBreakpoints,
                  builder: (context, viewport) =>
                      Text(viewport.runtimeType.toString()),
                ),
              ),
            ),
          ),
        );
      }

      // Default breakpoints would classify 700 and 1050 as TabletViewport.
      await pumpWidgetSize(700, 900);
      expect(find.text('PhoneViewport'), findsOneWidget);

      await pumpWidgetSize(1050, 800);
      expect(find.text('DesktopViewport'), findsOneWidget);

      // Default breakpoints would classify 1450 as DesktopViewport.
      late FacetdViewportClass captured;
      await tester.pumpWidget(
        _wrapWithTokens(
          Builder(
            builder: (context) {
              captured = context.viewportOf(breakpoints: customBreakpoints);
              return const SizedBox.shrink();
            },
          ),
          mediaSize: const Size(1450, 900),
        ),
      );
      expect(captured, isA<WideViewport>());

      final node = FacetdViewportNode(
        breakpoints: customBreakpoints,
        phoneSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Custom Phone'),
        ),
        tabletSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Custom Tablet'),
        ),
        desktopSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Custom Desktop'),
        ),
      );

      Future<void> pumpNodeSize(double width, double height) async {
        await tester.pumpWidget(
          _wrapWithTokens(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: Builder(
                  builder: (context) =>
                      renderFacetdNodeToFlutter(context, node),
                ),
              ),
            ),
          ),
        );
      }

      await pumpNodeSize(700, 900);
      expect(find.text('Custom Phone'), findsOneWidget);

      await pumpNodeSize(1050, 800);
      expect(find.text('Custom Desktop'), findsOneWidget);
    },
  );

  testWidgets(
    'renderFacetdNodeToFlutter falls back to MediaQuery width for unbounded horizontal axis',
    (tester) async {
      final node = const FacetdViewportNode()
          .desktop(all: () => const FacetdText('Desktop Node'))
          .phone(
            portrait: () => const FacetdText('Phone Portrait'),
            landscape: () => const FacetdText('Phone Landscape'),
          );

      Future<void> pumpHorizontal(Size mediaSize) async {
        await tester.pumpWidget(
          _wrapWithTokens(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                height: 300,
                child: Builder(
                  builder: (context) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: renderFacetdNodeToFlutter(context, node),
                  ),
                ),
              ),
            ),
            mediaSize: mediaSize,
          ),
        );
      }

      await pumpHorizontal(const Size(1280, 720));
      expect(find.text('Desktop Node'), findsOneWidget);

      // Width falls back to MediaQuery (500), height stays bounded (300) -> landscape.
      await pumpHorizontal(const Size(500, 900));
      expect(find.text('Phone Landscape'), findsOneWidget);
    },
  );

  testWidgets('renderFacetdNodeToFlutter renders oriented slots and fallback', (
    tester,
  ) async {
    _setViewSize(tester, const Size(1200, 1200));
    final orientedNode = FacetdViewportNode(
      tabletSlot: FacetdViewportSlot<FacetdNode>.oriented(
        portrait: () => const FacetdText('Tablet Portrait'),
        landscape: () => const FacetdText('Tablet Landscape'),
      ),
    );

    Future<void> pumpBox(
      double width,
      double height,
      FacetdViewportNode node,
    ) async {
      await tester.pumpWidget(
        _wrapWithTokens(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              height: height,
              child: Builder(
                builder: (context) => renderFacetdNodeToFlutter(context, node),
              ),
            ),
          ),
        ),
      );
    }

    await pumpBox(768, 1024, orientedNode);
    expect(find.text('Tablet Portrait'), findsOneWidget);

    await pumpBox(1024, 768, orientedNode);
    expect(find.text('Tablet Landscape'), findsOneWidget);

    final fallbackNode = FacetdViewportNode(
      fallback: () => const FacetdText('Fallback Node'),
    );
    await pumpBox(800, 600, fallbackNode);
    expect(find.text('Fallback Node'), findsOneWidget);
  });
}
