import type { Metadata } from "next";

import { ScreenerView } from "@/features/screener/screener-view";

export const metadata: Metadata = { title: "Stock Screener" };

export default function ScreenerPage() {
  return <ScreenerView />;
}
