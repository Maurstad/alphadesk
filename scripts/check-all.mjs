#!/usr/bin/env node
// Run every Phase 1 quality gate in order and stop at the first failure.
// Usage: pnpm check            (skip browser tests with SKIP_E2E=1, DB tests with SKIP_DB=1)
import { execSync } from "node:child_process";

const steps = [
  ["Python lint", "uv run ruff check . && uv run ruff format --check .", "apps/quant-api"],
  ["Python types", "uv run mypy", "apps/quant-api"],
  ["Python tests", "uv run pytest -q", "apps/quant-api"],
  ["TypeScript types", "pnpm -r typecheck", "."],
  ["Web lint", "pnpm --filter @alphadesk/web lint", "."],
  ["Web unit tests", "pnpm --filter @alphadesk/web test", "."],
  ["Web production build", "pnpm --filter @alphadesk/web build", "."],
];
if (!process.env.SKIP_E2E) steps.push(["Browser tests", "pnpm --filter @alphadesk/web test:e2e", "."]);
if (!process.env.SKIP_DB) steps.push(["Database migrations + RLS", "bash scripts/test-migrations.sh", "."]);

for (const [name, cmd, cwd] of steps) {
  console.log(`\n▶ ${name}`);
  try {
    execSync(cmd, { stdio: "inherit", cwd });
  } catch {
    console.error(`\n✖ ${name} failed`);
    process.exit(1);
  }
}
console.log("\n✔ All checks passed");
