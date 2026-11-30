import Link from "next/link";

import { BRAND_ICON as Icon } from "@/lib/navigation";

export function Brand() {
  return (
    <Link href="/dashboard" className="flex items-center gap-2" aria-label="AlphaDesk home">
      <Icon aria-hidden className="size-4 text-accent" />
      <span className="text-[13px] font-semibold tracking-tight text-foreground">AlphaDesk</span>
    </Link>
  );
}
