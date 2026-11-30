import type { Metadata } from "next";

import { PortfolioView } from "@/features/portfolio/portfolio-view";
import { isSupabaseConfigured } from "@/lib/env";

export const metadata: Metadata = { title: "Portfolio" };

export default function PortfolioPage() {
  return <PortfolioView supabaseConfigured={isSupabaseConfigured()} />;
}
