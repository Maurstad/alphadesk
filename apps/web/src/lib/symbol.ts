import { z } from "zod";

/**
 * Ticker symbol accepted from user input or URLs, e.g. "AAPL", "BRK.B", "EQNR.OL", "SAP.DE".
 * Validation only; it does not imply the instrument exists.
 */
export const symbolSchema = z
  .string()
  .trim()
  .min(1, "Enter a symbol")
  .max(20, "Symbol is too long")
  .transform((s) => s.toUpperCase())
  .pipe(z.string().regex(/^[A-Z0-9]{1,10}([.-][A-Z0-9]{1,6}){0,2}$/, "Invalid symbol format"));

export function parseSymbol(input: unknown): { ok: true; symbol: string } | { ok: false; error: string } {
  const decoded = typeof input === "string" ? safeDecode(input) : input;
  const result = symbolSchema.safeParse(decoded);
  if (result.success) return { ok: true, symbol: result.data };
  return { ok: false, error: result.error.issues[0]?.message ?? "Invalid symbol" };
}

function safeDecode(s: string): string {
  try {
    return decodeURIComponent(s);
  } catch {
    return s;
  }
}
