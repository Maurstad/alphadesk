import { describe, expect, it } from "vitest";

import { formatCompact, formatCurrency, formatInteger, formatIsoDate, formatPercent, MISSING } from "@/lib/format";

describe("format", () => {
  it("renders missing values as an em dash, never zero", () => {
    for (const v of [null, undefined, Number.NaN, Number.POSITIVE_INFINITY]) {
      expect(formatCurrency(v)).toBe(MISSING);
      expect(formatPercent(v)).toBe(MISSING);
      expect(formatCompact(v)).toBe(MISSING);
      expect(formatInteger(v)).toBe(MISSING);
    }
    expect(formatIsoDate(null)).toBe(MISSING);
    expect(formatIsoDate("not a date")).toBe(MISSING);
  });

  it("formats currency with ISO code", () => {
    expect(formatCurrency(1234.5, "NOK")).toBe("NOK 1,235");
  });

  it("formats fractions as percent", () => {
    expect(formatPercent(0.0125)).toBe("1.25%");
    expect(formatPercent(0.25, 0)).toBe("25%");
    expect(formatPercent(0.01, 1, true)).toBe("+1.0%");
  });

  it("formats compact and ISO date", () => {
    expect(formatCompact(2_000_000_000)).toBe("2B");
    expect(formatIsoDate("2000-01-03T22:00:00Z")).toBe("2000-01-03");
  });
});
