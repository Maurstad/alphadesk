import { describe, expect, it } from "vitest";

import { isActivePath, NAV_ITEMS } from "@/lib/navigation";

describe("navigation", () => {
  it("lists the nine sections in specification order", () => {
    expect(NAV_ITEMS.map((i) => i.label)).toEqual([
      "Dashboard",
      "Stock Screener",
      "Market Analysis",
      "Stock Analysis",
      "Watchlist",
      "Portfolio",
      "Risk Management",
      "Backtesting",
      "Settings",
    ]);
  });

  it("has unique absolute hrefs", () => {
    const hrefs = NAV_ITEMS.map((i) => i.href);
    expect(new Set(hrefs).size).toBe(hrefs.length);
    hrefs.forEach((h) => expect(h).toMatch(/^\/[a-z-]+$/));
  });

  it("matches nested paths but not prefixes of other words", () => {
    expect(isActivePath("/stocks", "/stocks")).toBe(true);
    expect(isActivePath("/stocks/MSFT", "/stocks")).toBe(true);
    expect(isActivePath("/stocksx", "/stocks")).toBe(false);
    expect(isActivePath("/dashboard", "/stocks")).toBe(false);
  });
});
