/**
 * Display formatting. Pure functions; no calculations on financial data.
 * Missing values render as an em dash, never as zero.
 */

export const MISSING = "—";

type Maybe<T> = T | null | undefined;

const isFiniteNumber = (v: Maybe<number>): v is number => typeof v === "number" && Number.isFinite(v);

export function formatCurrency(value: Maybe<number>, currency = "NOK", maximumFractionDigits = 0): string {
  if (!isFiniteNumber(value)) return MISSING;
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency,
    currencyDisplay: "code",
    maximumFractionDigits,
    minimumFractionDigits: 0,
  }).format(value);
}

/** `value` is a fraction: 0.0125 renders as "1.25%". */
export function formatPercent(value: Maybe<number>, fractionDigits = 2, signed = false): string {
  if (!isFiniteNumber(value)) return MISSING;
  const out = new Intl.NumberFormat("en-US", {
    style: "percent",
    minimumFractionDigits: fractionDigits,
    maximumFractionDigits: fractionDigits,
    signDisplay: signed ? "exceptZero" : "auto",
  }).format(value);
  return out;
}

export function formatCompact(value: Maybe<number>): string {
  if (!isFiniteNumber(value)) return MISSING;
  return new Intl.NumberFormat("en-US", { notation: "compact", maximumFractionDigits: 1 }).format(value);
}

export function formatInteger(value: Maybe<number>): string {
  if (!isFiniteNumber(value)) return MISSING;
  return new Intl.NumberFormat("en-US", { maximumFractionDigits: 0 }).format(value);
}

/** ISO date (YYYY-MM-DD) for analysis dates; avoids locale ambiguity. */
export function formatIsoDate(value: Maybe<string | Date>): string {
  if (!value) return MISSING;
  const d = typeof value === "string" ? new Date(value) : value;
  if (Number.isNaN(d.getTime())) return MISSING;
  return d.toISOString().slice(0, 10);
}
