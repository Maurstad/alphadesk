import { Metric, MetricGrid } from "@/components/common/metric";
import { Panel } from "@/components/common/panel";

export function PortfolioOverview() {
  return (
    <Panel title="Portfolio Overview" code="C">
      <MetricGrid>
        <Metric label="Total value (NOK)" />
        <Metric label="Cash (NOK)" />
        <Metric label="Invested capital" />
        <Metric label="Open positions" />
        <Metric label="Drawdown" />
        <Metric label="Open risk" />
      </MetricGrid>
      <p className="px-3 py-2 text-[11px] text-faint">No portfolio has been created yet.</p>
    </Panel>
  );
}
