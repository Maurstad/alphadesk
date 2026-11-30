import { MISSING } from "@/lib/format";
import { cn } from "@/lib/utils";

interface MetricProps {
  label: string;
  /** Pre-formatted value. `null` renders as missing. */
  value?: string | null;
  hint?: string;
  className?: string;
}

/** Label/value pair. Without a value it shows an em dash and "No data", never zero. */
export function Metric({ label, value = null, hint, className }: MetricProps) {
  const missing = value === null || value === MISSING;
  return (
    <div className={cn("flex min-w-0 flex-col gap-0.5 px-3 py-2", className)}>
      <dt className="truncate text-[10px] uppercase tracking-wide text-faint">{label}</dt>
      <dd className={cn("num text-sm", missing ? "text-faint" : "text-foreground")} data-missing={missing || undefined}>
        {missing ? MISSING : value}
      </dd>
      <span className="truncate text-[10px] text-faint">{missing ? "No data" : hint}</span>
    </div>
  );
}

export function MetricGrid({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <dl
      className={cn(
        "-mr-px grid grid-cols-2 sm:grid-cols-3 [&>*]:border-r [&>*]:border-b [&>*]:border-border",
        className,
      )}
    >
      {children}
    </dl>
  );
}
