"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

import { isActivePath, NAV_ITEMS } from "@/lib/navigation";
import { cn } from "@/lib/utils";

export function SidebarNav({ onNavigate }: { onNavigate?: () => void }) {
  const pathname = usePathname();
  return (
    <nav aria-label="Main" className="flex flex-col gap-px p-1.5">
      {NAV_ITEMS.map((item, index) => {
        const active = isActivePath(pathname, item.href);
        const Icon = item.icon;
        return (
          <Link
            key={item.href}
            href={item.href}
            onClick={onNavigate}
            aria-current={active ? "page" : undefined}
            className={cn(
              "group flex h-8 items-center gap-2.5 rounded-sm border-l-2 px-2.5 text-xs transition-colors",
              active
                ? "border-accent bg-surface-raised text-foreground"
                : "border-transparent text-muted hover:bg-surface-raised hover:text-foreground",
            )}
          >
            <Icon aria-hidden className={cn("size-3.5", active ? "text-accent" : "text-faint")} />
            <span className="flex-1 truncate">{item.label}</span>
            <span className="num text-[10px] text-faint">{index + 1}</span>
          </Link>
        );
      })}
    </nav>
  );
}
