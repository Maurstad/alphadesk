import type { Metadata, Viewport } from "next";
import type { ReactNode } from "react";

import "./globals.css";

export const metadata: Metadata = {
  title: { default: "AlphaDesk", template: "%s · AlphaDesk" },
  description: "Quantitative equity intelligence. Decision support only; no automated trading.",
  robots: { index: false, follow: false },
};

export const viewport: Viewport = {
  themeColor: "#0d0e10",
  colorScheme: "dark",
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en" className="dark">
      <body>{children}</body>
    </html>
  );
}
