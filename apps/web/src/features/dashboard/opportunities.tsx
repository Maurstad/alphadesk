import { EmptyState } from "@/components/common/empty-state";
import { Panel } from "@/components/common/panel";

const GROUPS = [
  {
    title: "Highest-ranked stocks",
    description: "Top composite scores. A high score alone is not a buy recommendation.",
  },
  { title: "New BUY candidates", description: "Requires quality, timing and risk conditions to align." },
  { title: "Watchlist candidates", description: "Strong scores waiting for an entry condition." },
  { title: "Approaching entry conditions", description: "Candidates close to a defined entry trigger." },
] as const;

export function Opportunities() {
  return (
    <Panel title="AlphaDesk Opportunities" code="B">
      <div className="grid grid-cols-1 sm:grid-cols-2">
        {GROUPS.map((g) => (
          <div key={g.title} className="border-b border-border sm:odd:border-r">
            <h3 className="px-3 pt-2 text-[11px] font-medium text-muted">{g.title}</h3>
            <EmptyState title="No candidates" description={g.description} className="pt-1" />
          </div>
        ))}
      </div>
    </Panel>
  );
}
