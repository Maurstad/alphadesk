import { describe, expect, it } from "vitest";

import { FUNDAMENTAL_PERCENT, parseFundamentalPercent, percentToFraction } from "@/lib/fundamental-weight";

describe("fundamental weight", () => {
  it("defaults to 15%", () => {
    expect(FUNDAMENTAL_PERCENT.default).toBe(15);
    expect(parseFundamentalPercent(undefined)).toEqual({ percent: 15, error: null });
    expect(parseFundamentalPercent("")).toEqual({ percent: 15, error: null });
  });

  it.each([
    ["0", 0],
    ["20", 20],
    ["50", 50],
    [["30", "40"], 30],
  ])("accepts %s", (input, expected) => {
    expect(parseFundamentalPercent(input)).toEqual({ percent: expected, error: null });
  });

  it.each(["-1", "51", "12.5", "abc", "1e9"])("rejects %s and falls back to default", (input) => {
    const r = parseFundamentalPercent(input);
    expect(r.percent).toBe(15);
    expect(r.error).toBeTruthy();
  });

  it("converts to the API fraction", () => {
    expect(percentToFraction(0)).toBe("0.00");
    expect(percentToFraction(15)).toBe("0.15");
    expect(percentToFraction(20)).toBe("0.20");
  });
});
