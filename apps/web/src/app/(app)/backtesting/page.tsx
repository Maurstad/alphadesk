import type { Metadata } from "next";

import { EmptyTable } from "@/components/common/empty-table";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";

export const metadata: Metadata = { title: "Backtesting" };

export default function BacktestingPage() {
  return (
    <>
      <PageHeader
        title="Backtesting"
        description="Point-in-time historical validation of model versions. Results are never used to tune on the test period."
      />
      <div className="p-2 lg:p-3">
        <Panel title="Backtest runs">
          <EmptyTable
            caption="Backtest runs"
            columns={["Run", "Model version", "Period", "Universe", "CAGR", "Max DD", "Hit rate", "Status"]}
            emptyTitle="No backtest runs"
            emptyDescription="Backtests require implemented scoring modules and historical point-in-time data."
          />
        </Panel>
      </div>
    </>
  );
}
