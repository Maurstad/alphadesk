import type { Metadata } from "next";

import { EmptyTable } from "@/components/common/empty-table";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";

export const metadata: Metadata = { title: "Watchlist" };

export default function WatchlistPage() {
  return (
    <>
      <PageHeader title="Watchlist" description="Instruments you are monitoring for an entry condition." />
      <div className="p-2 lg:p-3">
        <Panel title="Watched instruments">
          <EmptyTable
            caption="Watchlist"
            columns={["Symbol", "Name", "Added", "Composite", "Entry condition", "Distance", "Note"]}
            emptyTitle="Your watchlist is empty"
            emptyDescription="Sign-in and the database are required to save a watchlist. Neither is connected yet."
          />
        </Panel>
      </div>
    </>
  );
}
