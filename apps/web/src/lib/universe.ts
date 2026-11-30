/**
 * Investment universe rules from the product specification (docs/PRODUCT_SPEC.md).
 * The quant API holds the authoritative values in its settings; these mirror them for display.
 */
export const UNIVERSE_RULES = {
  regions: ["United States", "Europe"],
  direction: "Long-only",
  horizon: "1–6 months",
  minMarketCapUsd: 2_000_000_000,
  minAvgDailyValueUsd: 2_000_000,
  liquidityLookbackDays: 60,
  baseCurrency: "NOK",
  analysisFrequency: "Daily, after market close",
  execution: "Manual only",
} as const;
