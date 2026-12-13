# Facetd — brand & messaging

**Many facets. One experience.**  
Independent by design. Unified by contract.

Facetd (pronounced *faceted*) is the contract-driven microfrontend framework for Dart, Flutter and Jaspr. It enables independently developed feature packages to compose into a cohesive application through explicit, versioned contracts.

## Identity

Use **Facetd** in prose and `facetd` as the wordmark and technical package namespace (`facetd_core`, `facetd_runtime`, `facetd_flutter`, `facetd_jaspr`, `facetd_*`). Use "facet" as an informal description of a feature, not a new API primitive. GitHub repository renaming and public package publication are tracked separately as maintainer release actions.

| Asset | Purpose |
| --- | --- |
| [Mark](mark.svg) | Avatar, favicon, compact identity |
| [Dark wordmark](wordmark-dark.svg) | Dark backgrounds |
| [Light wordmark](wordmark-light.svg) | Light backgrounds |
| [README hero](hero.svg) | Repository and documentation |
| [Social preview](social-preview.svg) | Source for GitHub's 1280 × 640 social card; export to PNG before upload |

Keep clear space around the mark at least one quarter of its width; never stretch or recolor individual faces. Use a solid background for the hero. Use system sans-serif typography for headings and monospace for code. The vector source uses system font fallbacks; typography may vary by renderer.

| Color | Hex | Role |
| --- | --- | --- |
| Midnight | `#0D1117` | Dark canvas |
| Ice | `#67E8F9` | Primary accent |
| Cyan | `#0891B2` | Dark facet |
| Electric indigo | `#6366F1` | Secondary facet |
| Lavender | `#A5B4FC` | Highlight |
| Snow | `#F8FAFC` | Dark-background text |

## Positioning

- **Composition:** generated host composition, navigation graphs and deferred imports.
- **Contracts:** typed intents, results and events; explicit version constraints.
- **Isolation:** route-scoped dependencies and rendering fault boundaries.
- **Portability:** shared Dart feature logic and supported UI abstractions with Flutter and Jaspr adapters.
- **Governance:** architecture linting and contract surface locks.

Be precise: compile-time federation is not independent remote deployment. A rendering error boundary is not a security sandbox or a guarantee of process-level crash containment. Deferred loading behavior depends on the target/build. Shared UI applies to the supported abstraction, not arbitrary Flutter widgets.

## Launch kit

**Repository description:** Contract-driven microfrontends for Dart, Flutter and Jaspr. Independent by design. Unified by contract.

**Topics:** dart, flutter, jaspr, microfrontends, modular-architecture, code-generation, design-tokens, frontend-architecture.

**Launch copy (use after public release):**

> Meet Facetd: a contract-driven microfrontend framework for Dart, Flutter and Jaspr. Develop features independently, compose them through typed contracts, and enforce architectural boundaries with code generation and linting. Many facets. One experience.

## Launch sequence

1. Verify package availability and naming clearance on pub.dev for the `facetd_*` packages.
2. Verify release gates and publish only with maintainer approval; do not advertise unverified availability.
3. Demonstrate Launchpad in both renderers using the same supported feature implementation; record a short video showing a contract interaction, contained rendering error, and rejected illegal dependency.
4. Publish quick-start and migration documentation, package links and reproducible build measurements.
5. Announce in Dart, Flutter and Jaspr communities, then collect feedback and document real adoption.

The repository's visibility, GitHub settings, package publication, social preview upload and any external announcement are maintainer-controlled release actions. This directory contains source assets, not proof of publication or legal clearance.
