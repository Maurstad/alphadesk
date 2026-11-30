import type { Metadata } from "next";
import { BarChart3 } from "lucide-react";

import { EmptyState } from "@/components/common/empty-state";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";
import { SymbolSearch } from "@/features/stock-analysis/symbol-search";

export const metadata: Metadata = { title: "Stock Analysis" };

export default function StocksPage() {
  return (
    <>
      <PageHeader title="Stock Analysis" description="Quality, entry timing, risk fit and decision for one instrument." />
      <div className="grid gap-2 p-2 lg:p-3">
        <Panel title="Find instrument" bodyClassName="p-3">
          <SymbolSearch />
        </Panel>
        <Panel title="Recently analyzed">
          <EmptyState icon={BarChart3} title="No instruments analyzed yet" />
        </Panel>
      </div>
    </>
  );
}
