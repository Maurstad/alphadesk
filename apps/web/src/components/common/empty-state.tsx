import type { LucideIcon } from "lucide-react";
import type { ReactNode } from "react";

import { cn } from "@/lib/utils";

interface EmptyStateProps {
  title: string;
  description?: string;
  icon?: LucideIcon;
  action?: ReactNode;
  className?: string;
}

/** Honest placeholder for data that does not exist yet. Never shows invented values. */
export function EmptyState({ title, description, icon: Icon, action, className }: EmptyStateProps) {
  return (
    <div
      role="status"
      data-empty-state=""
      className={cn("flex flex-col items-start gap-1 px-3 py-4 text-xs", className)}
    >
      <div className="flex items-center gap-1.5 text-muted">
        {Icon ? <Icon aria-hidden className="size-3.5 text-faint" /> : null}
        <span className="font-medium">{title}</span>
      </div>
      {description ? <p className="max-w-prose text-faint">{description}</p> : null}
      {action ? <div className="mt-1.5">{action}</div> : null}
    </div>
  );
}
