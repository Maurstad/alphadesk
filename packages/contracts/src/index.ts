/**
 * Shared API contracts.
 *
 * Source of truth: the Pydantic schemas in apps/quant-api. Regenerate with
 * `pnpm contracts:generate` after changing them; never edit generated files.
 */
import type { components } from "./generated/quant-api";

export type { components, paths } from "./generated/quant-api";

type Schemas = components["schemas"];

export type HealthResponse = Schemas["HealthResponse"];
export type ProviderStatus = Schemas["ProviderStatus"];
export type ScoringModelResponse = Schemas["ScoringModelResponse"];
export type ScoringModuleDefinition = Schemas["ScoringModuleDefinition"];
export type ErrorResponse = Schemas["ErrorResponse"];
