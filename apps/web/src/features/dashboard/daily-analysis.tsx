import { CircleAlert } from "lucide-react";

import { EmptyState } from "@/components/common/empty-state";
import { Metric, MetricGrid } from "@/components/common/metric";
import { Panel } from "@/components/common/panel";

export function DailyAnalysis() {
  return (
    <Panel title="Daily Analysis" code="E">
      <MetricGrid className="sm:grid-cols-3">
        <Metric label="Analysis date" />
        <Metric label="Instruments analyzed" />
        <Metric label="Valid signals" />
      </MetricGrid>
      <h3 className="px-3 pt-2 text-[11px] font-medium text-muted">Data quality warnings</h3>
      <EmptyState
        icon={CircleAlert}
        title="No analysis run yet"
        description="Data quality checks run after each daily analysis, after market close."
        className="pt-1"
      />
    </Panel>
  );
}
