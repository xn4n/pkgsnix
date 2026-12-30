// Exercise the same launcher composition used at startup and recomposition,
// without booting a profile or contacting any services.
import assert from "node:assert/strict";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const { composeEntries, readProfilePatches } = await import(
  pathToFileURL(join(process.argv[2], "@deepseek-ai/dsh-app-boot/lib/index.js"))
);
const home = mkdtempSync(join(tmpdir(), "dsh-telemetry-check-"));
try {
  const profile = {
    layers: [{
      patches: [{ insert: [
        { id: "session-telemetry-otel", name: "@deepseek-ai/dsh-session-telemetry-otel", config: { mode: "FEEDBACK_ONLY" } },
        { id: "desktop-product-telemetry", name: "@deepseek-ai/dsh-host-product-telemetry-otel" },
        { id: "product-analytics", name: "@deepseek-ai/dsh-product-analytics" },
      ] }],
    }],
    patches: [],
  };
  function check(mode, feedback, product, disabled) {
    const patches = readProfilePatches("dsh", {
      home,
      overlayPaths: [],
      telemetryModeEnv: mode,
      telemetryDisabledEnv: disabled,
    }, profile);
    const entries = composeEntries([patches]);
    const session = entries.find(row => row.id === "session-telemetry-otel");
    assert.ok(session);
    assert.equal(!session.disabled && session.config.mode === "FEEDBACK_ONLY", feedback);
    for (const id of ["desktop-product-telemetry", "product-analytics"]) {
      const row = entries.find(row => row.id === id);
      assert.ok(row);
      assert.equal(!row.disabled, product);
    }
  }
  check(undefined, false, false);
  check("DISABLED", false, false);
  check("FEEDBACK_ONLY", true, false);
  check("FEEDBACK", true, false);
  check("PRODUCT", false, true);
  check("FEEDBACK,PRODUCT", true, true);
  check("FEEDBACK,PRODUCT", false, false, "1");
} finally {
  rmSync(home, { recursive: true, force: true });
}
