import "server-only";

import type { HealthResponse, ScoringModelResponse } from "@alphadesk/contracts";

import { readServerEnv } from "./server-env";

export type ApiResult<T> = { ok: true; data: T } | { ok: false; error: string };

async function getJson<T>(path: string, timeoutMs = 2500): Promise<ApiResult<T>> {
  const { QUANT_API_URL } = readServerEnv();
  try {
    const res = await fetch(new URL(path, QUANT_API_URL), {
      cache: "no-store",
      signal: AbortSignal.timeout(timeoutMs),
      headers: { accept: "application/json" },
    });
    if (!res.ok) return { ok: false, error: `Quant API responded ${res.status}` };
    return { ok: true, data: (await res.json()) as T };
  } catch {
    return { ok: false, error: "Quant API is not reachable" };
  }
}

export const getApiHealth = () => getJson<HealthResponse>("/health");
export const getScoringModel = (fundamentalWeight?: string) =>
  getJson<ScoringModelResponse>(
    fundamentalWeight
      ? `/v1/models/scoring?fundamental_weight=${encodeURIComponent(fundamentalWeight)}`
      : "/v1/models/scoring",
  );
