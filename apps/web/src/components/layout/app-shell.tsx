import type { ReactNode } from "react";

import { Brand } from "./brand";
import { MobileNav } from "./mobile-nav";
import { SidebarNav } from "./sidebar-nav";
import { StatusBar } from "./status-bar";

export function AppShell({ children }: { children: ReactNode }) {
  return (
    <div className="flex min-h-dvh">
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-50 focus:bg-surface focus:px-2 focus:py-1"
      >
        Skip to content
      </a>
      <aside className="sticky top-0 hidden h-dvh w-52 shrink-0 flex-col border-r border-border bg-surface lg:flex">
        <div className="flex h-11 items-center border-b border-border px-3">
          <Brand />
        </div>
        <SidebarNav />
        <div className="mt-auto border-t border-border px-3 py-2 text-[10px] leading-snug text-faint">
          <div className="uppercase tracking-wider">Quantitative Equity Intelligence</div>
          <div>Long-only · US &amp; Europe · 1–6 month horizon</div>
        </div>
      </aside>
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="sticky top-0 z-30 flex h-11 items-center gap-2 border-b border-border bg-background/95 px-2 backdrop-blur lg:px-4">
          <MobileNav />
          <div className="lg:hidden">
            <Brand />
          </div>
          <div className="ml-auto min-w-0">
            <StatusBar />
          </div>
        </header>
        <main id="main" className="min-w-0 flex-1">
          {children}
        </main>
      </div>
    </div>
  );
}
