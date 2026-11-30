import { Filter } from "lucide-react";

import { EmptyTable } from "@/components/common/empty-table";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";
import { Badge } from "@/components/ui/badge";
import { formatCompact } from "@/lib/format";
import { UNIVERSE_RULES as U } from "@/lib/universe";

export const SCREENER_COLUMNS = [
  "#",
  "Symbol",
  "Name",
  "Exchange",
  "Sector",
  "Mkt cap (USD)",
  "ADV 60d (USD)",
  "Composite",
  "Trend",
  "Mom",
  "RS",
  "Quality",
  "Volume",
  "Risk",
  "State",
] as const;

const CRITERIA: [string, string][] = [
  ["Regions", U.regions.join(", ")],
  ["Min. market cap", `USD ${formatCompact(U.minMarketCapUsd)}`],
  ["Min. avg. daily value", `USD ${formatCompact(U.minAvgDailyValueUsd)} / ${U.liquidityLookbackDays}d`],
  ["Direction", U.direction],
];

export function ScreenerView() {
  return (
    <>
      <PageHeader
        title="Stock Screener"
        description="Eligible universe ranked by composite score. Ranking is not a buy recommendation."
      />
      <div className="grid gap-2 p-2 lg:p-3">
        <Panel title="Universe criteria" actions={<Badge>Specification</Badge>}>
          <dl className="grid grid-cols-1 text-xs sm:grid-cols-2 xl:grid-cols-4">
            {CRITERIA.map(([k, v]) => (
              <div key={k} className="flex justify-between gap-3 border-b border-border px-3 py-1.5 sm:border-r">
                <dt className="text-faint">{k}</dt>
                <dd className="num text-right text-muted">{v}</dd>
              </div>
            ))}
          </dl>
          <p className="flex items-center gap-1.5 px-3 py-2 text-[11px] text-faint">
            <Filter aria-hidden className="size-3" />
            Additional filters become available when scores are computed.
          </p>
        </Panel>
        <Panel title="Results">
          <EmptyTable
            caption="Screener results"
            columns={SCREENER_COLUMNS}
            emptyTitle="No instruments in universe"
            emptyDescription="The universe is built from market data after the daily analysis. No data provider is connected yet."
          />
        </Panel>
      </div>
    </>
  );
}
