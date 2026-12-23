import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';

/// Minimal progressive-enhancement loader script served on the Jaspr SSR shell.
///
/// Kept deliberately tiny (< 4 KiB) so initial shell routes (`/`, `/catalog`)
/// never fetch Flutter Web engine assets. Only when a `#facetd-flutter-island`
/// host element is present (on authorized `/checkout/:cartId` routes) or
/// explicitly activated does it mount the deferred `/island/index.html` frame
/// and bridge origin-validated `facetd.hybrid.island` envelopes.
const String hybridIslandLoaderJs = r'''
(function () {
  "use strict";
  var CHANNEL = "facetd.hybrid.island";
  var VERSION = 1;
  var ORIGIN = window.location.origin;

  function mountIsland(hostEl) {
    if (!hostEl || hostEl.getAttribute("data-island-mounted") === "true") {
      return;
    }
    var src = hostEl.getAttribute("data-island-src");
    var cartId = hostEl.getAttribute("data-cart-id") || "cart_hybrid_1";
    var capsRaw = hostEl.getAttribute("data-acl-caps") || "";
    var deniedRaw = hostEl.getAttribute("data-acl-denied") || "";
    if (!src) return;

    hostEl.setAttribute("data-island-mounted", "true");
    hostEl.setAttribute("data-island-state", "loading");

    var mountTarget = hostEl.querySelector("[data-island-mount]") || hostEl;
    var statusEl = hostEl.querySelector("[data-island-status]");
    var logEl = document.querySelector("[data-payment-log]");

    var iframe = document.createElement("iframe");
    iframe.src = src;
    iframe.title = "Deferred Flutter Web Checkout MFE Island";
    iframe.className = "hybrid-island-frame";
    iframe.setAttribute("sandbox", "allow-scripts allow-same-origin");
    iframe.setAttribute("data-island-cart", cartId);
    mountTarget.innerHTML = "";
    mountTarget.appendChild(iframe);

    var caps = capsRaw ? capsRaw.split(",").filter(Boolean) : [];
    var denied = deniedRaw ? deniedRaw.split(",").filter(Boolean) : [];

    function postEnvelope(kind, payload) {
      if (!iframe.contentWindow) return;
      iframe.contentWindow.postMessage(
        JSON.stringify({
          channel: CHANNEL,
          version: VERSION,
          kind: kind,
          payload: payload
        }),
        ORIGIN
      );
    }

    window.addEventListener("message", function (event) {
      if (event.origin !== ORIGIN || event.source !== iframe.contentWindow) {
        return;
      }
      var msg;
      try {
        msg = typeof event.data === "string" ? JSON.parse(event.data) : null;
      } catch (_) {
        return;
      }
      if (!msg || msg.channel !== CHANNEL || msg.version !== VERSION) {
        return;
      }
      if (msg.kind === "island.ready") {
        hostEl.setAttribute("data-island-state", "ready");
        if (statusEl) {
          statusEl.textContent = "Flutter Web Island active (" + cartId + ")";
        }
        postEnvelope("acl.snapshot", { caps: caps, denied: denied });
        postEnvelope("bus.intent", {
          requestId: "req_boot_" + Date.now(),
          intentType: "checkout.start",
          data: { cartId: cartId }
        });
      } else if (msg.kind === "bus.event" && msg.payload) {
        if (msg.payload.eventType === "checkout.payment_authorized") {
          var tx = msg.payload.data && msg.payload.data.transactionId;
          if (statusEl && tx) {
            statusEl.textContent = "Payment authorized via Flutter island: " + tx;
          }
          if (logEl && tx) {
            var li = document.createElement("li");
            li.textContent = "PaymentAuthorized: " + tx;
            logEl.appendChild(li);
          }
        }
      }
    });
  }

  function init() {
    var hostEl = document.getElementById("facetd-flutter-island");
    if (hostEl && hostEl.getAttribute("data-auto-mount") === "true") {
      mountIsland(hostEl);
    }
    var trigger = document.querySelector("[data-activate-island]");
    if (trigger && hostEl) {
      trigger.addEventListener("click", function () {
        mountIsland(hostEl);
      });
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
''';

/// Combined DTCG token stylesheet + storefront layout rules (strictly bound to
/// `--facetd-*` CSS custom properties, zero raw visual literals).
String hybridStorefrontStylesheet() {
  return '''
${facetdUiStylesheet()}
.hybrid-shell {
  min-height: 100vh;
  background: var(--facetd-surface-background);
  color: var(--facetd-surface-text-primary);
  font-family: var(--facetd-typography-body-font-family, system-ui, sans-serif);
}
.hybrid-topbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: var(--facetd-spacing-md);
  padding: var(--facetd-spacing-md) var(--facetd-spacing-lg);
  background: var(--facetd-surface-primary);
  color: var(--facetd-surface-on-primary);
}
.hybrid-brand {
  font-weight: 700;
  font-size: 1.125rem;
  letter-spacing: 0.01em;
}
.hybrid-nav {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: var(--facetd-spacing-sm);
}
.hybrid-nav a,
.hybrid-nav button {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-height: 24px;
  min-width: 24px;
  color: var(--facetd-surface-on-primary);
  text-decoration: none;
  padding: 6px var(--facetd-spacing-sm);
  border-radius: var(--facetd-radius-small);
  border: 1px solid currentColor;
  background: transparent;
  cursor: pointer;
  font: inherit;
}
.hybrid-nav a:focus-visible,
.hybrid-nav button:focus-visible {
  outline: 2px solid var(--facetd-surface-on-primary);
  outline-offset: 2px;
}
@media (forced-colors: active) {
  .hybrid-nav a:focus-visible,
  .hybrid-nav button:focus-visible {
    outline: 2px solid Highlight;
    outline-offset: 2px;
  }
}
.hybrid-main {
  max-width: 1040px;
  margin: 0 auto;
  padding: var(--facetd-spacing-lg);
}
.hybrid-hero {
  display: grid;
  gap: var(--facetd-spacing-md);
  margin-bottom: var(--facetd-spacing-lg);
}
.hybrid-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
  gap: var(--facetd-spacing-md);
}
.hybrid-product-card {
  display: flex;
  flex-direction: column;
  gap: var(--facetd-spacing-sm);
}
.hybrid-price {
  font-size: 1.25rem;
  font-weight: 700;
  color: var(--facetd-surface-primary);
  margin: 0;
}
.hybrid-actions {
  display: flex;
  flex-wrap: wrap;
  gap: var(--facetd-spacing-sm);
  margin-top: var(--facetd-spacing-sm);
}
.hybrid-metrics {
  display: flex;
  flex-wrap: wrap;
  gap: var(--facetd-spacing-md);
  margin-top: var(--facetd-spacing-md);
}
.hybrid-island-container {
  margin-top: var(--facetd-spacing-md);
  border-radius: var(--facetd-radius-medium);
  overflow: hidden;
  background: var(--facetd-surface-surface);
  border: 1px solid var(--facetd-surface-border, currentColor);
}
.hybrid-island-frame {
  width: 100%;
  min-height: 590px;
  border: 0;
  display: block;
}
.hybrid-status-note {
  padding: var(--facetd-spacing-sm);
  border-radius: var(--facetd-radius-small);
  background: var(--facetd-surface-surface);
}
''';
}
