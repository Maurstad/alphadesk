import type { ComponentProps } from "react";

import { cn } from "@/lib/utils";

export function Input({ className, ...props }: ComponentProps<"input">) {
  return (
    <input
      data-slot="input"
      className={cn(
        "h-7 w-full min-w-0 rounded-md border border-border-strong bg-background px-2 text-xs text-foreground placeholder:text-faint disabled:opacity-50 aria-invalid:border-negative",
        className,
      )}
      {...props}
    />
  );
}
