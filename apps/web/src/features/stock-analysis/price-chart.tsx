"use client";

import { LineChart } from "lucide-react";
import { useEffect, useRef } from "react";

import { EmptyState } from "@/components/common/empty-state";

/** One daily OHLC bar as delivered by the API. Dates are ISO `YYYY-MM-DD`. */
export interface ChartBar {
  time: string;
  open: number;
  high: number;
  low: number;
  close: number;
}

interface PriceChartProps {
  bars: readonly ChartBar[] | null;
  height?: number;
}

/**
 * Candlestick chart using TradingView Lightweight Charts (v5 API).
 * Renders only real bars passed in; with no bars it shows an empty state.
 */
export function PriceChart({ bars, height = 320 }: PriceChartProps) {
  const container = useRef<HTMLDivElement>(null);
  const hasData = !!bars && bars.length > 0;

  useEffect(() => {
    if (!hasData || !container.current) return;
    let disposed = false;
    let cleanup: (() => void) | undefined;

    void import("lightweight-charts").then(({ createChart, CandlestickSeries, ColorType }) => {
      if (disposed || !container.current) return;
      const css = getComputedStyle(document.documentElement);
      const token = (name: string) => css.getPropertyValue(name).trim();
      const chart = createChart(container.current, {
        autoSize: true,
        layout: {
          background: { type: ColorType.Solid, color: token("--surface") },
          textColor: token("--muted"),
          fontSize: 11,
          attributionLogo: true,
        },
        grid: { vertLines: { color: token("--border") }, horzLines: { color: token("--border") } },
        rightPriceScale: { borderColor: token("--border-strong") },
        timeScale: { borderColor: token("--border-strong") },
      });
      const series = chart.addSeries(CandlestickSeries, {
        upColor: token("--positive"),
        downColor: token("--negative"),
        borderVisible: false,
        wickUpColor: token("--positive"),
        wickDownColor: token("--negative"),
      });
      series.setData(bars.map((b) => ({ ...b })));
      chart.timeScale().fitContent();
      cleanup = () => chart.remove();
    });

    return () => {
      disposed = true;
      cleanup?.();
    };
  }, [bars, hasData]);

  if (!hasData) {
    return (
      <EmptyState
        icon={LineChart}
        title="No price history"
        description="Daily prices appear here when a market data provider is connected."
      />
    );
  }

  return <div ref={container} style={{ height }} className="w-full" data-testid="price-chart" />;
}
