import type { Metadata } from "next";
import { notFound } from "next/navigation";

import { EmptyTable } from "@/components/common/empty-table";
import { Metric, MetricGrid } from "@/components/common/metric";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";
import { Badge } from "@/components/ui/badge";
import { OtherDecisionLayers, StockQualityPanel } from "@/features/stock-analysis/decision-layers";
import { PriceChart } from "@/features/stock-analysis/price-chart";
import { SymbolSearch } from "@/features/stock-analysis/symbol-search";
import { getScoringModel } from "@/lib/quant-api";
import { parseSymbol } from "@/lib/symbol";

type Props = { params: Promise<{ symbol: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const parsed = parseSymbol((await params).symbol);
  return { title: parsed.ok ? parsed.symbol : "Stock Analysis" };
}

export default async function StockDetailPage({ params }: Props) {
  const parsed = parseSymbol((await params).symbol);
  if (!parsed.ok) notFound();
  const model = await getScoringModel();

  return (
    <>
      <PageHeader
        title={parsed.symbol}
        description="Instrument data has not been loaded. Nothing below is estimated or simulated."
        actions={<Badge variant="warning">Not in database</Badge>}
      />
      <div className="grid gap-2 p-2 lg:grid-cols-12 lg:p-3">
        <div className="lg:col-span-12">
          <Panel title="Find instrument" bodyClassName="p-3">
            <SymbolSearch initial={parsed.symbol} />
          </Panel>
        </div>
        <div className="grid content-start gap-2 lg:col-span-8">
          <Panel title="Price (daily)">
            <PriceChart bars={null} />
          </Panel>
          <Panel title="Fundamentals">
            <MetricGrid className="sm:grid-cols-4">
              <Metric label="Market cap (USD)" />
              <Metric label="ADV 60d (USD)" />
              <Metric label="ROIC" />
              <Metric label="Net debt / EBITDA" />
            </MetricGrid>
          </Panel>
          <Panel title="Signal history">
            <EmptyTable
              caption="Signal history"
              columns={["Date", "Signal", "Model version", "Composite", "Status"]}
              emptyTitle="No signals"
            />
          </Panel>
        </div>
        <div className="grid content-start gap-2 lg:col-span-4">
          <StockQualityPanel model={model.ok ? model.data : null} />
          <OtherDecisionLayers />
        </div>
      </div>
    </>
  );
}
