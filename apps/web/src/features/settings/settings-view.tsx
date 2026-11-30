import type { HealthResponse, ScoringModelResponse } from "@alphadesk/contracts";

import { EmptyState } from "@/components/common/empty-state";
import { PageHeader } from "@/components/common/page-header";
import { Panel } from "@/components/common/panel";
import { Badge } from "@/components/ui/badge";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { formatCompact, formatPercent } from "@/lib/format";
import type { PercentResult } from "@/lib/fundamental-weight";

import { FundamentalWeightForm } from "./fundamental-weight-form";
import { UNIVERSE_RULES as U } from "@/lib/universe";

interface SettingsViewProps {
  fundamental: PercentResult;
  health: HealthResponse | null;
  healthError: string | null;
  scoring: ScoringModelResponse | null;
  supabaseConfigured: boolean;
}

function Row({ k, v }: { k: string; v: React.ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-3 border-b border-border px-3 py-1.5 text-xs last:border-0">
      <dt className="text-faint">{k}</dt>
      <dd className="text-right text-muted">{v}</dd>
    </div>
  );
}

export function SettingsView({ fundamental, health, healthError, scoring, supabaseConfigured }: SettingsViewProps) {
  return (
    <>
      <PageHeader title="Settings" description="System status, data sources and model configuration." />
      <div className="grid gap-2 p-2 lg:grid-cols-2 lg:p-3">
        <Panel title="System status">
          <dl>
            <Row
              k="Quant API"
              v={health ? <Badge variant="positive">Online · v{health.version}</Badge> : <Badge variant="negative">{healthError ?? "Offline"}</Badge>}
            />
            <Row k="API environment" v={health?.environment ?? "—"} />
            <Row
              k="Database (web)"
              v={<Badge variant={supabaseConfigured ? "positive" : "warning"}>{supabaseConfigured ? "Configured" : "Not configured"}</Badge>}
            />
            <Row
              k="Database (API)"
              v={health ? <Badge variant={health.database_configured ? "positive" : "warning"}>{health.database_configured ? "Configured" : "Not configured"}</Badge> : "—"}
            />
          </dl>
        </Panel>
        <Panel title="Investment universe">
          <dl>
            <Row k="Regions" v={U.regions.join(", ")} />
            <Row k="Direction" v={U.direction} />
            <Row k="Horizon" v={U.horizon} />
            <Row k="Min. market cap" v={<span className="num">USD {formatCompact(U.minMarketCapUsd)}</span>} />
            <Row k="Min. avg. daily value" v={<span className="num">USD {formatCompact(U.minAvgDailyValueUsd)} / {U.liquidityLookbackDays}d</span>} />
            <Row k="Base currency" v={U.baseCurrency} />
            <Row k="Analysis" v={U.analysisFrequency} />
            <Row k="Execution" v={U.execution} />
          </dl>
        </Panel>
        <Panel title="Data providers">
          {health ? (
            <Table>
              <caption className="sr-only">Data providers</caption>
              <TableHeader>
                <TableRow>
                  <TableHead>Provider</TableHead>
                  <TableHead>Credentials</TableHead>
                  <TableHead>Adapter</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {health.providers.map((p) => (
                  <TableRow key={p.source}>
                    <TableCell className="text-muted">{p.display_name}</TableCell>
                    <TableCell>
                      <Badge variant={p.configured ? "positive" : "neutral"}>{p.configured ? "Set" : "Not set"}</Badge>
                    </TableCell>
                    <TableCell>
                      <Badge variant={p.implemented ? "positive" : "neutral"}>{p.implemented ? "Ready" : "Not implemented"}</Badge>
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          ) : (
            <EmptyState title="Provider status unavailable" description="Start the quant API to see provider status." />
          )}
          <p className="border-t border-border px-3 py-2 text-[11px] text-faint">
            API keys are configured on the server only and are never shown here.
          </p>
        </Panel>
        <Panel title="Scoring model">
          <FundamentalWeightForm percent={fundamental.percent} error={fundamental.error} />
          {scoring ? (
            <Table>
              <caption className="sr-only">Scoring model weights</caption>
              <TableHeader>
                <TableRow>
                  <TableHead>Module</TableHead>
                  <TableHead className="text-right">Weight</TableHead>
                  <TableHead>Status</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {scoring.modules.map((m) => (
                  <TableRow key={m.key}>
                    <TableCell className="text-muted">{m.label}</TableCell>
                    <TableCell className="num text-right">{formatPercent(Number(m.weight), 1)}</TableCell>
                    <TableCell>
                      <Badge>{m.status.replace("_", " ")}</Badge>
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          ) : (
            <EmptyState title="Scoring model unavailable" description="Start the quant API to see the model definition." />
          )}
          <p className="border-t border-border px-3 py-2 text-[11px] text-faint">
            Model version: <span className="num">{scoring?.model_version ?? "—"}</span>
          </p>
        </Panel>
      </div>
    </>
  );
}
