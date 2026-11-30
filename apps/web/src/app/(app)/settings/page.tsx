import type { Metadata } from "next";

import { SettingsView } from "@/features/settings/settings-view";
import { isSupabaseConfigured } from "@/lib/env";
import { getApiHealth, getScoringModel } from "@/lib/quant-api";

export const metadata: Metadata = { title: "Settings" };
export const dynamic = "force-dynamic";

export default async function SettingsPage() {
  const [health, scoring] = await Promise.all([getApiHealth(), getScoringModel()]);
  return (
    <SettingsView
      health={health.ok ? health.data : null}
      healthError={health.ok ? null : health.error}
      scoring={scoring.ok ? scoring.data : null}
      supabaseConfigured={isSupabaseConfigured()}
    />
  );
}
