import { EmptyTable } from "@/components/common/empty-table";
import { Metric, MetricGrid } from "@/components/common/metric";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";
import { Badge } from "@/components/ui/badge";

export function PortfolioView({ supabaseConfigured }: { supabaseConfigured: boolean }) {
  return (
    <>
      <PageHeader
        title="Portfolio"
        description="Your positions and trade journal, valued in NOK. Trades are recorded manually."
        actions={<Badge variant={supabaseConfigured ? "neutral" : "warning"}>{supabaseConfigured ? "Sign-in required" : "Database not configured"}</Badge>}
      />
      <div className="grid gap-2 p-2 lg:p-3">
        <Panel title="Summary">
          <MetricGrid className="sm:grid-cols-3 xl:grid-cols-6">
            <Metric label="Total value (NOK)" />
            <Metric label="Cash (NOK)" />
            <Metric label="Invested capital" />
            <Metric label="Unrealized P/L" />
            <Metric label="Drawdown" />
            <Metric label="Open risk" />
          </MetricGrid>
        </Panel>
        <Panel title="Open positions">
          <EmptyTable
            caption="Open positions"
            columns={["Symbol", "Qty", "Avg cost", "Ccy", "Last", "Value (NOK)", "P/L", "Stop", "Risk (NOK)", "Weight"]}
            emptyTitle="No open positions"
            emptyDescription="Positions you record after manual execution will appear here."
          />
        </Panel>
        <Panel title="Trade journal">
          <EmptyTable
            caption="Trade journal"
            columns={["Date", "Symbol", "Side", "Qty", "Price", "Ccy", "FX to NOK", "Fees", "Signal ref", "Note"]}
            emptyTitle="No trades recorded"
          />
        </Panel>
      </div>
    </>
  );
}
