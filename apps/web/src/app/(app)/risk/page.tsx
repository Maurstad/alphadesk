import type { Metadata } from "next";

import { RiskView } from "@/features/risk/risk-view";

export const metadata: Metadata = { title: "Risk Management" };

export default function RiskPage() {
  return <RiskView />;
}
