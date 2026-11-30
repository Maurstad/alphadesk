import type { ReactNode } from "react";

interface PageHeaderProps {
  title: string;
  description?: string;
  actions?: ReactNode;
}

export function PageHeader({ title, description, actions }: PageHeaderProps) {
  return (
    <div className="flex flex-wrap items-end justify-between gap-2 border-b border-border px-4 py-2.5">
      <div className="min-w-0">
        <h1 className="text-sm font-semibold text-foreground">{title}</h1>
        {description ? <p className="text-xs text-faint">{description}</p> : null}
      </div>
      {actions}
    </div>
  );
}
