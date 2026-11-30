import type { ReactNode } from "react";

import { cn } from "@/lib/utils";

interface PanelProps {
  title: string;
  /** Short code shown before the title, e.g. "A". */
  code?: string;
  actions?: ReactNode;
  className?: string;
  bodyClassName?: string;
  children: ReactNode;
}

/** Dense bordered section used for every data block. */
export function Panel({ title, code, actions, className, bodyClassName, children }: PanelProps) {
  const id = `panel-${title.toLowerCase().replace(/[^a-z0-9]+/g, "-")}`;
  return (
    <section aria-labelledby={id} className={cn("flex min-w-0 flex-col overflow-hidden border border-border bg-surface", className)}>
      <header className="flex h-8 shrink-0 items-center justify-between gap-2 border-b border-border px-3">
        <h2 id={id} className="flex items-center gap-2 text-[11px] font-semibold uppercase tracking-wider text-muted">
          {code ? <span className="num text-faint">{code}</span> : null}
          {title}
        </h2>
        {actions}
      </header>
      <div className={cn("min-w-0 flex-1", bodyClassName)}>{children}</div>
    </section>
  );
}
