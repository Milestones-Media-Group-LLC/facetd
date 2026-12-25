# facetd_ui

Pure-Dart declarative UI primitives (`FacetdNode`), navigation abstraction (`FacetdNavigator`), and stateful view controllers (`FacetdViewController`) for **[Facetd](https://github.com/Milestones-Media-Group-LLC/facetd)** (*Many facets. One experience.*), rendered identically by [`facetd_ui_flutter`](https://pub.dev/packages/facetd_ui_flutter) and [`facetd_ui_jaspr`](https://pub.dev/packages/facetd_ui_jaspr).

## Installation

```yaml
dependencies:
  facetd_ui: ^0.3.0
```

## Built-in Nodes vs. `FacetdCustomSlot`

Prefer a typed `FacetdNode` when a surface has shared cross-platform semantics:

- **Built-in nodes** cover standard layout, navigation, form, selection, image, and media primitives (`FacetdLink`, `FacetdChip`, `FacetdSegmentedControl`, `FacetdSelect`, `FacetdSwitch`, `FacetdImage`, `FacetdForm`, `FacetdWrap`, `FacetdVideo`, `FacetdAudio`).
- **Delegate-backed media nodes** (`FacetdVideo`, `FacetdAudio`) keep `facetd_ui` and `facetd_ui_flutter` free of native/platform-plugin dependencies. `facetd_ui_jaspr` lowers them natively to `<video playsinline>` and `<audio>`; `facetd_ui_flutter` resolves a host-registered `FacetdFlutterVideoDelegate` or `FacetdFlutterAudioDelegate` from `MicroScope`, falling back to `node.fallback` or a tokenized placeholder card when unregistered.
- **`FacetdCustomSlot`** is the escape hatch for bespoke, app-specific widgets, complex editors, or hybrid Flutter islands that do not share a reusable cross-platform primitive contract.

## License

MIT. See [LICENSE](LICENSE).
