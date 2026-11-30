import { PageHeader } from "@/components/common/page-header";
import { Badge } from "@/components/ui/badge";

import { DailyAnalysis } from "./daily-analysis";
import { MarketOverview } from "./market-overview";
import { Opportunities } from "./opportunities";
import { PortfolioOverview } from "./portfolio-overview";
import { RiskOverview } from "./risk-overview";

export function DashboardView() {
  return (
    <>
      <PageHeader
        title="Dashboard"
        description="Daily overview after market close. All sections are empty until real data is connected."
        actions={<Badge variant="warning">No data source</Badge>}
      />
      <div className="grid grid-cols-1 gap-2 p-2 lg:p-3 xl:grid-cols-12">
        <div className="xl:col-span-12">
          <MarketOverview />
        </div>
        <div className="xl:col-span-7">
          <Opportunities />
        </div>
        <div className="xl:col-span-5">
          <PortfolioOverview />
        </div>
        <div className="xl:col-span-7">
          <RiskOverview />
        </div>
        <div className="xl:col-span-5">
          <DailyAnalysis />
        </div>
      </div>
    </>
  );
}
