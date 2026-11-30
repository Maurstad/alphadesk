import { EmptyState } from "@/components/common/empty-state";
import { EmptyTable } from "@/components/common/empty-table";
import { Metric, MetricGrid } from "@/components/common/metric";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";
import { Badge } from "@/components/ui/badge";

/** Risk policy parameters are deliberately undefined until decided and documented. */
const POLICY = [
  "Max risk per position",
  "Max open portfolio risk",
  "Max position weight",
  "Max sector exposure",
  "Max drawdown before review",
  "Correlation warning threshold",
] as const;

export function RiskView() {
  return (
    <>
      <PageHeader title="Risk Management" description="Position risk, exposures, drawdown and correlation, measured in NOK." />
      <div className="grid gap-2 p-2 lg:grid-cols-12 lg:p-3">
        <Panel title="Portfolio risk" className="lg:col-span-12">
          <MetricGrid className="sm:grid-cols-4">
            <Metric label="Open risk (NOK)" />
            <Metric label="Open risk (% of equity)" />
            <Metric label="Current drawdown" />
            <Metric label="Max drawdown" />
          </MetricGrid>
        </Panel>
        <Panel title="Risk per position" className="lg:col-span-7">
          <EmptyTable
            caption="Risk per position"
            columns={["Symbol", "Entry", "Stop", "Distance", "Risk (NOK)", "% of equity"]}
            emptyTitle="No open positions"
          />
        </Panel>
        <Panel title="Risk policy" className="lg:col-span-5" actions={<Badge variant="warning">Not defined</Badge>}>
          <dl className="text-xs">
            {POLICY.map((p) => (
              <div key={p} className="flex justify-between gap-3 border-b border-border px-3 py-1.5 last:border-0">
                <dt className="text-muted">{p}</dt>
                <dd className="num text-faint">Not set</dd>
              </div>
            ))}
          </dl>
        </Panel>
        <Panel title="Sector exposure" className="lg:col-span-4">
          <EmptyState title="No exposure" description="Requires open positions." />
        </Panel>
        <Panel title="Currency exposure" className="lg:col-span-4">
          <EmptyState title="No exposure" description="Requires open positions and FX rates." />
        </Panel>
        <Panel title="Correlation warnings" className="lg:col-span-4">
          <EmptyState title="No warnings" description="Requires at least two positions and price history." />
        </Panel>
      </div>
    </>
  );
}
