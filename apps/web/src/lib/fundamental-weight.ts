import { z } from "zod";

/** Owner-adjustable Fundamental Quality weight, in whole percent. Mirrors the quant API limits. */
export const FUNDAMENTAL_PERCENT = { default: 15, min: 0, max: 50 } as const;

const percentSchema = z.coerce
  .number()
  .int("Use a whole percentage")
  .min(FUNDAMENTAL_PERCENT.min, `Minimum is ${FUNDAMENTAL_PERCENT.min}%`)
  .max(FUNDAMENTAL_PERCENT.max, `Maximum is ${FUNDAMENTAL_PERCENT.max}%`);

export type PercentResult = { percent: number; error: string | null };

/** Parse the `fq` search parameter. Missing → default; invalid → default plus an error message. */
export function parseFundamentalPercent(input: unknown): PercentResult {
  const raw = Array.isArray(input) ? input[0] : input;
  if (raw === undefined || raw === null || raw === "") return { percent: FUNDAMENTAL_PERCENT.default, error: null };
  const parsed = percentSchema.safeParse(raw);
  if (parsed.success) return { percent: parsed.data, error: null };
  return { percent: FUNDAMENTAL_PERCENT.default, error: parsed.error.issues[0]?.message ?? "Invalid value" };
}

/** API expects a fraction with two decimals, e.g. 20 → "0.20". */
export function percentToFraction(percent: number): string {
  return (percent / 100).toFixed(2);
}
