import { Badge } from "@/components/ui/badge";
import { MISSING } from "@/lib/format";

/**
 * Global data status. Until a data provider is connected every field is shown as
 * unavailable. Values must come from the database, never from client-side guesses.
 */
export function StatusBar() {
  return (
    <div className="flex min-w-0 items-center gap-3 overflow-hidden text-[11px] text-faint">
      <span className="hidden items-center gap-1.5 md:flex">
        Data
        <Badge variant="warning">Not connected</Badge>
      </span>
      <span className="hidden whitespace-nowrap sm:inline">
        Last analysis <span className="num text-muted">{MISSING}</span>
      </span>
      <span className="whitespace-nowrap">
        Base <span className="num text-muted">NOK</span>
      </span>
      <Badge variant="neutral" title="Decision support only. AlphaDesk never executes trades.">
        Manual execution
      </Badge>
    </div>
  );
}
