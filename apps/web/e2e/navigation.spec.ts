import { expect, test } from "@playwright/test";

const ROUTES = [
  { path: "/dashboard", label: "Dashboard", heading: "Dashboard" },
  { path: "/screener", label: "Stock Screener", heading: "Stock Screener" },
  { path: "/market", label: "Market Analysis", heading: "Market Analysis" },
  { path: "/stocks", label: "Stock Analysis", heading: "Stock Analysis" },
  { path: "/watchlist", label: "Watchlist", heading: "Watchlist" },
  { path: "/portfolio", label: "Portfolio", heading: "Portfolio" },
  { path: "/risk", label: "Risk Management", heading: "Risk Management" },
  { path: "/backtesting", label: "Backtesting", heading: "Backtesting" },
  { path: "/settings", label: "Settings", heading: "Settings" },
] as const;

test.describe("routes", () => {
  for (const r of ROUTES) {
    test(`${r.path} renders without errors or horizontal overflow`, async ({ page }) => {
      const errors: string[] = [];
      page.on("pageerror", (e) => errors.push(e.message));
      const response = await page.goto(r.path);
      expect(response?.status()).toBe(200);
      await expect(page.getByRole("heading", { level: 1, name: r.heading })).toBeVisible();
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
      );
      expect(overflow).toBeLessThanOrEqual(0);
      expect(errors).toEqual([]);
    });
  }

  test("root redirects to dashboard", async ({ page }) => {
    await page.goto("/");
    await expect(page).toHaveURL(/\/dashboard$/);
  });

  test("unknown route shows not found", async ({ page }) => {
    const response = await page.goto("/no-such-page");
    expect(response?.status()).toBe(404);
    await expect(page.getByText("Page not found.")).toBeVisible();
  });
});

test.describe("navigation", () => {
  test("desktop sidebar navigates to every section", async ({ page, isMobile }) => {
    test.skip(isMobile, "desktop only");
    await page.goto("/dashboard");
    const nav = page.getByRole("navigation", { name: "Main" });
    for (const r of ROUTES) {
      await nav.getByRole("link", { name: r.label }).click();
      await expect(page).toHaveURL(new RegExp(`${r.path}$`));
      await expect(page.getByRole("heading", { level: 1, name: r.heading })).toBeVisible();
      await expect(nav.getByRole("link", { name: r.label })).toHaveAttribute("aria-current", "page");
    }
  });

  test("mobile menu opens and navigates", async ({ page, isMobile }) => {
    test.skip(!isMobile, "mobile only");
    await page.goto("/dashboard");
    await expect(page.getByRole("navigation", { name: "Main" })).toBeHidden();
    for (const r of ROUTES.slice(1)) {
      await page.getByRole("button", { name: "Open navigation" }).click();
      const dialog = page.getByRole("dialog");
      await dialog.getByRole("link", { name: r.label }).click();
      await expect(dialog).toBeHidden();
      await expect(page).toHaveURL(new RegExp(`${r.path}$`));
      await expect(page.getByRole("heading", { level: 1, name: r.heading })).toBeVisible();
    }
  });
});
