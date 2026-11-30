import { expect, test } from "@playwright/test";

test("dashboard shows honest empty states for all five sections", async ({ page }) => {
  await page.goto("/dashboard");
  for (const name of ["Market Overview", "AlphaDesk Opportunities", "Portfolio Overview", "Risk Overview", "Daily Analysis"]) {
    await expect(page.getByRole("region", { name: new RegExp(name, "i") })).toBeVisible();
  }
  // Every metric value is the missing marker; no numbers are shown.
  const values = await page.locator("main dd").allTextContents();
  expect(values.length).toBeGreaterThan(10);
  expect(values.every((v) => v === "—")).toBe(true);
  await expect(page.getByText("No data source")).toBeVisible();
  await expect(page.getByText(/demo/i)).toHaveCount(0);
});

test("stock search validates input and opens the analysis page", async ({ page }) => {
  await page.goto("/stocks");
  const input = page.getByRole("textbox", { name: "Symbol" });
  await input.fill("<bad>");
  await page.getByRole("button", { name: "Analyze" }).click();
  await expect(page.getByText("Invalid symbol format")).toBeVisible();
  await input.fill("sap.de");
  await page.getByRole("button", { name: "Analyze" }).click();
  await expect(page).toHaveURL(/\/stocks\/SAP\.DE$/);
  await expect(page.getByRole("heading", { level: 1, name: "SAP.DE" })).toBeVisible();
  await expect(page.getByText("No price history")).toBeVisible();
  for (const name of ["Stock quality", "Entry timing", "Portfolio risk fit", "Trading decision"]) {
    await expect(page.getByRole("region", { name: new RegExp(name, "i") })).toBeVisible();
  }
});

test("invalid symbol in URL returns 404", async ({ page }) => {
  const response = await page.goto("/stocks/%3Cscript%3E");
  expect(response?.status()).toBe(404);
});

test("fundamental weight can be chosen on Settings (default 15%)", async ({ page }) => {
  await page.goto("/settings");
  const input = page.getByRole("spinbutton", { name: "Fundamental Quality weight" });
  await expect(input).toHaveValue("15");
  await input.fill("20");
  await page.getByRole("button", { name: "Apply" }).click();
  await expect(page).toHaveURL(/\/settings\?fq=20$/);
  await expect(input).toHaveValue("20");
  await page.getByRole("link", { name: "Reset to 15%" }).click();
  await expect(input).toHaveValue("15");

  await page.goto("/settings?fq=70");
  await expect(page.getByText(/Maximum is 50%/)).toBeVisible();
  await expect(input).toHaveValue("15");
});
