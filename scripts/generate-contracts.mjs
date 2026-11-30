#!/usr/bin/env node
// Regenerate shared TypeScript contracts from the quant API's OpenAPI schema.
// 1) export openapi.json from FastAPI (Python), 2) generate TS types from it.
import { execSync } from "node:child_process";

const run = (cmd, cwd) => execSync(cmd, { stdio: "inherit", cwd });

run("uv run python scripts/export_openapi.py", "apps/quant-api");
run("pnpm --filter @alphadesk/contracts generate", ".");
