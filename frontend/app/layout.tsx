import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Bira | Hotel PDF Intelligence",
  description: "Turn scanned hotel reports into trusted analytics, quality checks, and dashboard-ready KPIs."
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
