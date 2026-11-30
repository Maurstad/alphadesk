import Link from "next/link";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { FUNDAMENTAL_PERCENT } from "@/lib/fundamental-weight";

/**
 * Lets the owner choose how much Fundamental Quality counts in the composite score.
 * Plain GET form (works without client JavaScript). The other modules are rescaled by the
 * quant API so the total stays 100 %. Not persisted until sign-in and the database exist.
 */
export function FundamentalWeightForm({ percent, error }: { percent: number; error: string | null }) {
  const isDefault = percent === FUNDAMENTAL_PERCENT.default;
  return (
    <form method="get" action="/settings" className="flex flex-col gap-1.5 border-b border-border px-3 py-2.5">
      <label htmlFor="fq" className="text-xs text-muted">
        Fundamental Quality weight
      </label>
      <div className="flex flex-wrap items-center gap-1.5">
        <Input
          id="fq"
          name="fq"
          type="number"
          inputMode="numeric"
          min={FUNDAMENTAL_PERCENT.min}
          max={FUNDAMENTAL_PERCENT.max}
          step={1}
          defaultValue={percent}
          aria-invalid={error ? true : undefined}
          aria-describedby="fq-help"
          className="num w-20"
        />
        <span className="text-xs text-faint">%</span>
        <Button type="submit" variant="outline">
          Apply
        </Button>
        {isDefault ? null : (
          <Button asChild variant="ghost">
            <Link href="/settings">Reset to {FUNDAMENTAL_PERCENT.default}%</Link>
          </Button>
        )}
      </div>
      {error ? <p className="text-[11px] text-negative">{error}. Showing the default.</p> : null}
      <p id="fq-help" className="text-[11px] text-faint">
        {FUNDAMENTAL_PERCENT.min}–{FUNDAMENTAL_PERCENT.max}%, default {FUNDAMENTAL_PERCENT.default}%. The other
        five modules keep their proportions and are scaled so the total is 100%. Preview only: saving
        requires sign-in (later phase).
      </p>
    </form>
  );
}
