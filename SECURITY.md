# Facetd Security Policy

## Reporting a Vulnerability

Please report suspected security vulnerabilities privately through [GitHub Private Vulnerability Reporting](https://github.com/Milestones-Media-Group-LLC/facetd/security/advisories/new). Do not open public GitHub issues for security flaws, and do not include live secrets, tokens, customer data, or exploit payloads in public discussions.

- **Acknowledgment target:** Within 5 business days.
- **Coordination:** Maintainers will confirm reproduction details, work on a fix and regression test, and coordinate advisory publication once patched package versions are available.

## Security Model & Boundaries

- **Compile-time federation:** Facetd composes independently owned packages at build time (including Dart deferred imports where supported by the target). It is not a remote code loader for untrusted third-party bundles.
- **Rendering error boundaries (`MicroBoundary`):** `MicroBoundary` (Flutter) and `JasprMicroBoundary` (Jaspr) isolate widget/component subtree exceptions and clean up per-route `MicroScope` leases. They are UI fault-containment boundaries, not OS, process, or security sandboxes.
- **Client-side capability ACLs:** `evaluateAcl`, `CapabilityGrantController`, `CapabilityBusInterceptor`, and `@MicroRoute(requiredCaps:)` enforce deterministic UI route/bus gating inside the client app. Always enforce authoritative authentication and authorization on your backend; client capability grants are not a replacement for server-side access control.
- **Static & contract verification:** `facetd_lint` (`facetd_lints`) and `contract.lock.json` (`INV-01..INV-08`) verify package isolation, pure-Dart contracts, deferred loading boundaries, and breaking contract surface changes at build/CI time.
