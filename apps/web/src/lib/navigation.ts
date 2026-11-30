import {
  Activity,
  BarChart3,
  Briefcase,
  FlaskConical,
  Gauge,
  LayoutDashboard,
  type LucideIcon,
  ScanSearch,
  Settings,
  ShieldAlert,
  Star,
} from "lucide-react";

export interface NavItem {
  href: string;
  label: string;
  shortLabel: string;
  icon: LucideIcon;
  description: string;
}

/** Main application navigation, in the order defined by the product specification. */
export const NAV_ITEMS: readonly NavItem[] = [
  {
    href: "/dashboard",
    label: "Dashboard",
    shortLabel: "Dashboard",
    icon: LayoutDashboard,
    description: "Market, opportunities, portfolio and risk at a glance",
  },
  {
    href: "/screener",
    label: "Stock Screener",
    shortLabel: "Screener",
    icon: ScanSearch,
    description: "Rank the eligible universe by composite score",
  },
  {
    href: "/market",
    label: "Market Analysis",
    shortLabel: "Market",
    icon: Activity,
    description: "Regimes, indices and breadth for the US and Europe",
  },
  {
    href: "/stocks",
    label: "Stock Analysis",
    shortLabel: "Stocks",
    icon: BarChart3,
    description: "Quality, timing and risk for a single instrument",
  },
  {
    href: "/watchlist",
    label: "Watchlist",
    shortLabel: "Watchlist",
    icon: Star,
    description: "Instruments you are monitoring",
  },
  {
    href: "/portfolio",
    label: "Portfolio",
    shortLabel: "Portfolio",
    icon: Briefcase,
    description: "Positions, cash and trade journal",
  },
  {
    href: "/risk",
    label: "Risk Management",
    shortLabel: "Risk",
    icon: ShieldAlert,
    description: "Position risk, exposures and drawdown",
  },
  {
    href: "/backtesting",
    label: "Backtesting",
    shortLabel: "Backtest",
    icon: FlaskConical,
    description: "Historical validation of model versions",
  },
  {
    href: "/settings",
    label: "Settings",
    shortLabel: "Settings",
    icon: Settings,
    description: "System status, data sources and model configuration",
  },
] as const;

export const BRAND_ICON = Gauge;

/** True when `pathname` belongs to the section rooted at `href`. */
export function isActivePath(pathname: string, href: string): boolean {
  return pathname === href || pathname.startsWith(`${href}/`);
}
