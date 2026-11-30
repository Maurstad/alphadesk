import { Globe2 } from "lucide-react";

import { EmptyState } from "@/components/common/empty-state";
import { Metric, MetricGrid } from "@/components/common/metric";
import { Panel } from "@/components/common/panel";
import { EmptyTable } from "@/components/common/empty-table";

export function MarketOverview() {
  return (
    <Panel title="Market Overview" code="A">
      <MetricGrid className="grid-cols-2 sm:grid-cols-4">
        <Metric label="US market regime" />
        <Metric label="European market regime" />
        <Metric label="Market breadth" />
        <Metric label="Market status" />
      </MetricGrid>
      <EmptyTable
        caption="Major indices"
        columns={["Index", "Region", "Last", "1D", "Trend"]}
        emptyTitle="No index data"
        emptyDescription="Major indices appear here once a market data provider is connected."
      />
      <div className="border-t border-border">
        <EmptyState icon={Globe2} title="Last update: never" description="No daily analysis has been run." />
      </div>
    </Panel>
  );
}
