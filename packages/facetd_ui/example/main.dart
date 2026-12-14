import 'package:facetd_ui/facetd_ui.dart';

void main() {
  const FacetdNode tree = FacetdScaffold(
    title: 'Notes',
    body: FacetdCenteredContainer(
      padding: FacetdSpacingRole.md,
      child: FacetdCard(
        child: FacetdColumn(
          gap: FacetdSpacingRole.sm,
          children: <FacetdNode>[
            FacetdText(
              'Renderer-independent UI',
              typography: FacetdTypographyRole.headingMd,
            ),
            FacetdButton(label: 'Create', icon: FacetdIcon.add),
          ],
        ),
      ),
    ),
  );

  final buttons = findFacetdNodes<FacetdButton>(tree);
  assert(buttons.length == 1);
  assert(buttons.single.label == 'Create');
}
