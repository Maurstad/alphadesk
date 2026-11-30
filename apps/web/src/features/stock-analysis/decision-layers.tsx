import type { ScoringModelResponse } from "@alphadesk/contracts";

import { EmptyState } from "@/components/common/empty-state";
import { Panel } from "@/components/common/panel";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { formatPercent, MISSING } from "@/lib/format";

/**
 * The product separates four questions. Each has its own panel so that a high
 * score is never presented as a buy decision.
 */
export function StockQualityPanel({ model }: { model: ScoringModelResponse | null }) {
  return (
    <Panel title="1 · Stock quality" actions={<span className="text-[10px] text-faint">Composite score</span>}>
      {model ? (
        <Table>
          <caption className="sr-only">Score modules</caption>
          <TableHeader>
            <TableRow>
              <TableHead>Module</TableHead>
              <TableHead className="text-right">Weight</TableHead>
              <TableHead className="text-right">Score</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {model.modules.map((m) => (
              <TableRow key={m.key}>
                <TableCell className="text-muted">{m.label}</TableCell>
                <TableCell className="num text-right text-muted">{formatPercent(Number(m.weight), 1)}</TableCell>
                <TableCell className="num text-right text-faint">{MISSING}</TableCell>
              </TableRow>
            ))}
            <TableRow>
              <TableCell className="font-medium">Composite</TableCell>
              <TableCell className="num text-right text-muted">{formatPercent(1, 0)}</TableCell>
              <TableCell className="num text-right text-faint">{MISSING}</TableCell>
            </TableRow>
          </TableBody>
        </Table>
      ) : (
        <EmptyState
          title="Scoring model unavailable"
          description="The quant API is not reachable, so module definitions cannot be shown."
        />
      )}
      <p className="border-t border-border px-3 py-2 text-[11px] text-faint">
        Scoring modules are not implemented yet ({model?.model_version ?? "no model version"}).
      </p>
    </Panel>
  );
}

const OTHER_LAYERS = [
  ["2 · Entry timing", "No entry assessment", "Whether current price action offers a defined entry. Independent of score."],
  ["3 · Portfolio risk fit", "No risk assessment", "Position size, stop distance and exposure impact on your portfolio."],
  ["4 · Trading decision", "No decision", "Only when quality, timing and risk all qualify. Execution is always manual."],
] as const;

export function OtherDecisionLayers() {
  return (
    <>
      {OTHER_LAYERS.map(([title, empty, description]) => (
        <Panel key={title} title={title}>
          <EmptyState title={empty} description={description} />
        </Panel>
      ))}
    </>
  );
}
