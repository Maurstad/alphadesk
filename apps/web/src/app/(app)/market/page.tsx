import type { Metadata } from "next";

import { EmptyTable } from "@/components/common/empty-table";
import { Metric, MetricGrid } from "@/components/common/metric";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";

export const metadata: Metadata = { title: "Market Analysis" };

export default function MarketPage() {
  return (
    <>
      <PageHeader title="Market Analysis" description="Market regime, indices and breadth for the US and Europe." />
      <div className="grid gap-2 p-2 lg:grid-cols-2 lg:p-3">
        {(["United States", "Europe"] as const).map((region) => (
          <Panel key={region} title={`${region} regime`}>
            <MetricGrid className="grid-cols-2">
              <Metric label="Regime" />
              <Metric label="Trend" />
              <Metric label="Breadth (% above 200d)" />
              <Metric label="Volatility" />
            </MetricGrid>
          </Panel>
        ))}
        <Panel title="Major indices" className="lg:col-span-2">
          <EmptyTable
            caption="Major indices"
            columns={["Index", "Region", "Last", "1D", "1M", "3M", "Regime"]}
            emptyTitle="No index data"
            emptyDescription="Index levels appear here once a market data provider is connected."
          />
        </Panel>
        <Panel title="Sector breadth" className="lg:col-span-2">
          <EmptyTable
            caption="Sector breadth"
            columns={["Sector", "Region", "Constituents", "% above 50d", "% above 200d"]}
            emptyTitle="No breadth data"
          />
        </Panel>
      </div>
    </>
  );
}
