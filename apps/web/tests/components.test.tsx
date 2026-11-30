import { render, screen, within } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";

import { Metric } from "@/components/common/metric";
import { DashboardView } from "@/features/dashboard/dashboard-view";
import { PriceChart } from "@/features/stock-analysis/price-chart";
import { ScreenerView, SCREENER_COLUMNS } from "@/features/screener/screener-view";
import { OtherDecisionLayers, StockQualityPanel } from "@/features/stock-analysis/decision-layers";

vi.mock("next/navigation", () => ({ useRouter: () => ({ push: vi.fn() }), usePathname: () => "/dashboard" }));

describe("Metric", () => {
  it("shows missing state instead of a number", () => {
    render(<Metric label="Cash (NOK)" />);
    const value = screen.getByText("—");
    expect(value).toHaveAttribute("data-missing", "true");
    expect(screen.getByText("No data")).toBeInTheDocument();
  });
});

describe("Dashboard", () => {
  it("renders the five required sections", () => {
    render(<DashboardView />);
    for (const name of ["Market Overview", "AlphaDesk Opportunities", "Portfolio Overview", "Risk Overview", "Daily Analysis"]) {
      expect(screen.getByRole("region", { name: new RegExp(name, "i") })).toBeInTheDocument();
    }
  });

  it("shows no fabricated numbers in any metric", () => {
    const { container } = render(<DashboardView />);
    const values = container.querySelectorAll("dd");
    expect(values.length).toBeGreaterThan(10);
    values.forEach((dd) => expect(dd.textContent).toBe("—"));
    expect(container.querySelectorAll("[data-empty-state]").length).toBeGreaterThan(5);
  });

  it("states that a high score is not a buy recommendation", () => {
    render(<DashboardView />);
    expect(screen.getByText(/high score alone is not a buy recommendation/i)).toBeInTheDocument();
  });
});

describe("Screener", () => {
  it("has the defined columns and an empty result", () => {
    render(<ScreenerView />);
    const table = screen.getByRole("table", { name: "Screener results" });
    expect(within(table).getAllByRole("columnheader")).toHaveLength(SCREENER_COLUMNS.length);
    expect(within(table).getByText("No instruments in universe")).toBeInTheDocument();
  });
});

describe("Stock analysis", () => {
  it("chart shows an empty state without bars", () => {
    render(<PriceChart bars={null} />);
    expect(screen.getByText("No price history")).toBeInTheDocument();
    expect(screen.queryByTestId("price-chart")).toBeNull();
  });

  it("keeps quality, timing, risk and decision as separate panels", () => {
    render(
      <>
        <StockQualityPanel model={null} />
        <OtherDecisionLayers />
      </>,
    );
    for (const name of ["Stock quality", "Entry timing", "Portfolio risk fit", "Trading decision"]) {
      expect(screen.getByRole("region", { name: new RegExp(name, "i") })).toBeInTheDocument();
    }
  });

  it("lists module weights from the API without inventing scores", () => {
    render(
      <StockQualityPanel
        model={{
          model_version: "composite-v0-spec",
          fundamental_weight: "0.15",
          fundamental_weight_default: "0.15",
          fundamental_weight_min: "0",
          fundamental_weight_max: "0.50",
          modules: [{ key: "trend", label: "Trend", weight: "0.25", status: "not_implemented" }],
        }}
      />,
    );
    expect(screen.getByText("Trend")).toBeInTheDocument();
    expect(screen.getAllByText("25.0%").length).toBeGreaterThan(0);
    expect(screen.getAllByText("—").length).toBe(2);
  });
});
