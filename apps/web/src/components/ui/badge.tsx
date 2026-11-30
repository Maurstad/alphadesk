import { cva, type VariantProps } from "class-variance-authority";
import type { ComponentProps } from "react";

import { cn } from "@/lib/utils";

const badgeVariants = cva(
  "inline-flex items-center gap-1 rounded-sm border px-1.5 py-px text-[10px] font-medium uppercase tracking-wide whitespace-nowrap",
  {
    variants: {
      variant: {
        neutral: "border-border-strong text-muted",
        positive: "border-positive/40 text-positive",
        negative: "border-negative/40 text-negative",
        warning: "border-warning/40 text-warning",
        demo: "border-demo/50 text-demo",
      },
    },
    defaultVariants: { variant: "neutral" },
  },
);

export function Badge({ className, variant, ...props }: ComponentProps<"span"> & VariantProps<typeof badgeVariants>) {
  return <span data-slot="badge" className={cn(badgeVariants({ variant }), className)} {...props} />;
}
