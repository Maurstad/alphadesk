import type { Metadata } from "next";

import { SettingsView } from "@/features/settings/settings-view";
import { isSupabaseConfigured } from "@/lib/env";
import { parseFundamentalPercent, percentToFraction } from "@/lib/fundamental-weight";
import { getApiHealth, getScoringModel } from "@/lib/quant-api";

export const metadata: Metadata = { title: "Settings" };
export const dynamic = "force-dynamic";

type Props = { searchParams: Promise<Record<string, string | string[] | undefined>> };

export default async function SettingsPage({ searchParams }: Props) {
  const fundamental = parseFundamentalPercent((await searchParams).fq);
  const [health, scoring] = await Promise.all([
    getApiHealth(),
    getScoringModel(percentToFraction(fundamental.percent)),
  ]);
  return (
    <SettingsView
      fundamental={fundamental}
      health={health.ok ? health.data : null}
      healthError={health.ok ? null : health.error}
      scoring={scoring.ok ? scoring.data : null}
      supabaseConfigured={isSupabaseConfigured()}
    />
  );
}
