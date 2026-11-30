import { EmptyState } from "@/components/common/empty-state";
import { Panel } from "@/components/common/panel";

const ITEMS = [
  ["Risk per position", "Distance to stop as share of portfolio, per open position."],
  ["Sector exposure", "Share of invested capital by sector."],
  ["Currency exposure", "Exposure by trading currency, measured in NOK."],
  ["Correlation warnings", "Pairs of holdings with high return correlation."],
] as const;

export function RiskOverview() {
  return (
    <Panel title="Risk Overview" code="D">
      <div className="grid grid-cols-1 sm:grid-cols-2">
        {ITEMS.map(([title, description]) => (
          <div key={title} className="border-b border-border sm:odd:border-r">
            <h3 className="px-3 pt-2 text-[11px] font-medium text-muted">{title}</h3>
            <EmptyState title="No open positions" description={description} className="pt-1 pb-2.5" />
          </div>
        ))}
      </div>
    </Panel>
  );
}
