"use client";

import {
  Activity,
  AlertTriangle,
  BarChart3,
  CheckCircle2,
  Database,
  FileSearch,
  Gauge,
  Hotel,
  LineChart,
  ReceiptText,
  ShieldCheck,
  Upload,
  WalletCards
} from "lucide-react";
import { ChangeEvent, useEffect, useMemo, useState } from "react";

import {
  DashboardData,
  DailyRevenue,
  Occupancy,
  QualityEvent,
  RoomPerformance,
  fallbackDashboardData,
  loadDashboardData
} from "@/lib/data";

const navItems = [
  { key: "overview", label: "Overview", icon: Gauge },
  { key: "revenue", label: "Revenue", icon: LineChart },
  { key: "occupancy", label: "Occupancy", icon: Hotel },
  { key: "tax", label: "Tax Exempt", icon: ReceiptText },
  { key: "quality", label: "Data Quality", icon: ShieldCheck },
  { key: "ingestion", label: "Ingestion", icon: Upload },
  { key: "trace", label: "Source Trace", icon: FileSearch }
] as const;

type SectionKey = (typeof navItems)[number]["key"];

function formatMoney(value: number) {
  return new Intl.NumberFormat("en-US", { style: "currency", currency: "USD", maximumFractionDigits: 0 }).format(value);
}

function formatDecimalMoney(value: number) {
  return new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" }).format(value);
}

function formatPercent(value: number) {
  return `${(value * 100).toFixed(1)}%`;
}

function shortDate(value: string) {
  return new Intl.DateTimeFormat("en-US", { month: "short", day: "numeric" }).format(new Date(`${value}T00:00:00`));
}

function monthLabel(value: string) {
  return new Intl.DateTimeFormat("en-US", { month: "short", year: "2-digit" }).format(new Date(`${value}T00:00:00`));
}

function BarSparkline({ rows, valueKey, labelKey }: { rows: Record<string, unknown>[]; valueKey: string; labelKey: string }) {
  const max = Math.max(...rows.map((row) => Number(row[valueKey]) || 0), 1);

  return (
    <div className="bar-sparkline">
      {rows.map((row) => {
        const value = Number(row[valueKey]) || 0;
        const label = String(row[labelKey]);
        return (
          <div className="bar-item" key={label} title={`${label}: ${value.toLocaleString()}`}>
            <div className="bar-track">
              <span style={{ height: `${Math.max(8, (value / max) * 100)}%` }} />
            </div>
            <small>{label.includes("-") ? monthLabel(label) : label}</small>
          </div>
        );
      })}
    </div>
  );
}

function RevenueRibbon({ rows }: { rows: DailyRevenue[] }) {
  const max = Math.max(...rows.map((row) => row.total_charges), 1);

  return (
    <div className="ribbon-chart">
      {rows.map((row) => (
        <div className="ribbon-row" key={row.business_date}>
          <span>{shortDate(row.business_date)}</span>
          <div className="ribbon-track">
            <i style={{ width: `${Math.max(6, (row.room_rental / max) * 100)}%` }} />
            <b style={{ width: `${Math.max(4, (row.tax / max) * 100)}%` }} />
          </div>
          <strong>{formatMoney(row.total_charges)}</strong>
        </div>
      ))}
    </div>
  );
}

function KpiCard({ label, value, detail, tone }: { label: string; value: string; detail: string; tone: "teal" | "coral" | "gold" | "green" }) {
  return (
    <article className={`kpi-card ${tone}`}>
      <span>{label}</span>
      <strong>{value}</strong>
      <small>{detail}</small>
    </article>
  );
}

function StatusBadge({ status }: { status: string }) {
  return <span className={`status ${status.toLowerCase().replaceAll("_", "-")}`}>{status.replaceAll("_", " ")}</span>;
}

function SeverityBadge({ severity }: { severity: string }) {
  return <span className={`severity ${severity}`}>{severity}</span>;
}

function OverviewSection({ data }: { data: DashboardData }) {
  const monthlyRevenue = data.occupancy.map((row) => ({
    report_month: row.report_month,
    room_rental: row.room_rental
  }));

  return (
    <>
      <section className="kpi-grid" aria-label="Executive KPIs">
        <KpiCard label="Total revenue" value={formatMoney(data.overview.total_revenue)} detail="Charges across loaded months" tone="teal" />
        <KpiCard label="Occupancy" value={formatPercent(data.overview.occupancy_rate)} detail={`${data.overview.rooms_rented.toLocaleString()} room nights`} tone="green" />
        <KpiCard label="ADR" value={formatDecimalMoney(data.overview.average_daily_rate)} detail="Average daily room rate" tone="gold" />
        <KpiCard label="Quality score" value={`${data.overview.data_quality_score}/100`} detail="Duplicate and validation aware" tone="coral" />
      </section>

      <section className="dashboard-grid two">
        <div className="panel">
          <div className="panel-heading">
            <div>
              <span className="eyebrow">Monthly Pace</span>
              <h2>Room Revenue Trend</h2>
            </div>
            <BarChart3 size={20} />
          </div>
          <BarSparkline rows={monthlyRevenue} valueKey="room_rental" labelKey="report_month" />
        </div>

        <div className="panel">
          <div className="panel-heading">
            <div>
              <span className="eyebrow">Operational Mix</span>
              <h2>Current Signal</h2>
            </div>
            <Activity size={20} />
          </div>
          <div className="signal-stack">
            <div>
              <span>Room revenue</span>
              <strong>{formatMoney(data.overview.room_revenue)}</strong>
            </div>
            <div>
              <span>Total payments</span>
              <strong>{formatMoney(data.overview.total_payments)}</strong>
            </div>
            <div>
              <span>Tax collected</span>
              <strong>{formatMoney(data.overview.total_tax)}</strong>
            </div>
          </div>
        </div>
      </section>
    </>
  );
}

function RevenueSection({ rows }: { rows: DailyRevenue[] }) {
  const totals = rows.reduce(
    (acc, row) => {
      acc.cash += row.cash;
      acc.credit += row.credit;
      acc.tax += row.tax;
      return acc;
    },
    { cash: 0, credit: 0, tax: 0 }
  );

  return (
    <section className="dashboard-grid two">
      <div className="panel wide">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Daily Ledger</span>
            <h2>Charges and Room Rental</h2>
          </div>
          <WalletCards size={20} />
        </div>
        <RevenueRibbon rows={rows} />
      </div>

      <div className="panel">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Payments</span>
            <h2>Cash vs Credit</h2>
          </div>
          <Database size={20} />
        </div>
        <div className="donut-wrap">
          <div
            className="donut"
            style={{
              background: `conic-gradient(#007c89 0 ${Math.round((totals.credit / (totals.cash + totals.credit)) * 100)}%, #f05d5e 0)`
            }}
          >
            <span>{formatMoney(totals.cash + totals.credit)}</span>
          </div>
          <dl className="legend">
            <div>
              <dt>Credit</dt>
              <dd>{formatMoney(totals.credit)}</dd>
            </div>
            <div>
              <dt>Cash</dt>
              <dd>{formatMoney(totals.cash)}</dd>
            </div>
            <div>
              <dt>Tax</dt>
              <dd>{formatMoney(totals.tax)}</dd>
            </div>
          </dl>
        </div>
      </div>
    </section>
  );
}

function OccupancySection({ occupancy, rooms }: { occupancy: Occupancy[]; rooms: RoomPerformance[] }) {
  return (
    <section className="dashboard-grid two">
      <div className="panel">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Occupancy</span>
            <h2>Month-by-Month</h2>
          </div>
          <Hotel size={20} />
        </div>
        <div className="occupancy-list">
          {occupancy.map((row) => (
            <div className="occupancy-row" key={row.report_month}>
              <span>{monthLabel(row.report_month)}</span>
              <div>
                <i style={{ width: `${Math.max(4, row.occupancy_rate * 100)}%` }} />
              </div>
              <strong>{formatPercent(row.occupancy_rate)}</strong>
            </div>
          ))}
        </div>
      </div>

      <div className="panel">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Rooms</span>
            <h2>Performance Heat</h2>
          </div>
          <BarChart3 size={20} />
        </div>
        <div className="room-grid">
          {rooms.map((room) => (
            <article className="room-tile" key={room.room_number}>
              <span>Room {room.room_number}</span>
              <strong>{formatMoney(room.total_room_rental)}</strong>
              <small>{formatPercent(room.percent_occupied)} occupied</small>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}

function TaxSection({ data }: { data: DashboardData }) {
  const total = data.taxExempt.reduce((sum, row) => sum + row.revenue, 0);
  const max = Math.max(...data.taxExempt.map((row) => row.revenue), 1);

  return (
    <section className="dashboard-grid two">
      <div className="panel">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Tax Exempt</span>
            <h2>Revenue Watchlist</h2>
          </div>
          <ReceiptText size={20} />
        </div>
        <div className="watchlist">
          {data.taxExempt.map((row) => (
            <div className="watch-row" key={`${row.business_date}-${row.guest_hash}`}>
              <span>{shortDate(row.business_date)}</span>
              <div className="ribbon-track">
                <i style={{ width: `${Math.max(8, (row.revenue / max) * 100)}%` }} />
              </div>
              <strong>{formatMoney(row.revenue)}</strong>
            </div>
          ))}
        </div>
      </div>

      <div className="panel accent-panel">
        <span className="eyebrow">Tax Exposure</span>
        <h2>{formatMoney(total)}</h2>
        <p>Tax-exempt room rental is retained with anonymized guest identifiers and source lineage for controlled review.</p>
        <div className="pill-row">
          <span>Guest hashes only</span>
          <span>Source traced</span>
          <span>Chat-safe</span>
        </div>
      </div>
    </section>
  );
}

function QualitySection({ events }: { events: QualityEvent[] }) {
  return (
    <section className="panel full">
      <div className="panel-heading">
        <div>
          <span className="eyebrow">Validation</span>
          <h2>Quality Events</h2>
        </div>
        <ShieldCheck size={20} />
      </div>
      <div className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Severity</th>
              <th>Event</th>
              <th>Entity</th>
              <th>Message</th>
            </tr>
          </thead>
          <tbody>
            {events.map((event) => (
              <tr key={`${event.event_type}-${event.entity_key}`}>
                <td><SeverityBadge severity={event.severity} /></td>
                <td>{event.event_type.replaceAll("_", " ")}</td>
                <td>{event.entity_type}</td>
                <td>{event.message}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}

function IngestionSection({ data, onUpload }: { data: DashboardData; onUpload: (event: ChangeEvent<HTMLInputElement>) => void }) {
  return (
    <section className="dashboard-grid two">
      <div className="panel upload-panel">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Pipeline</span>
            <h2>Upload PDF</h2>
          </div>
          <Upload size={20} />
        </div>
        <label className="dropzone">
          <Upload size={28} />
          <span>Select a hotel PDF</span>
          <small>Registration, duplicate detection, classification, and quarantine happen before analytics loading.</small>
          <input type="file" accept="application/pdf" onChange={onUpload} />
        </label>
      </div>

      <div className="panel">
        <div className="panel-heading">
          <div>
            <span className="eyebrow">Recent Runs</span>
            <h2>Ingestion Timeline</h2>
          </div>
          <CheckCircle2 size={20} />
        </div>
        <div className="timeline">
          {data.ingestionRuns.map((run) => (
            <article className="timeline-row" key={run.id}>
              <span />
              <div>
                <strong>{run.original_filename}</strong>
                <small>{run.report_type.replaceAll("_", " ")} - {run.classification_confidence}% confidence</small>
              </div>
              <StatusBadge status={run.status} />
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}

function SourceTraceSection({ data }: { data: DashboardData }) {
  const traceRows = [
    { metric: "Total revenue", view: "mart.v_dashboard_overview", source: "Monthly Report pages 1-26", lineage: "fact_monthly_summary" },
    { metric: "Room performance", view: "mart.v_room_performance", source: "Occupancy Report pages 1-3", lineage: "fact_room_occupancy" },
    { metric: "Tax exempt revenue", view: "mart.v_tax_exempt", source: "Tax Exempt Report pages 1-4", lineage: "fact_tax_exempt_revenue" },
    { metric: "Quality score", view: "mart.v_data_quality", source: "Pipeline validation rules", lineage: "fact_data_quality_event" }
  ];

  return (
    <section className="panel full">
      <div className="panel-heading">
        <div>
          <span className="eyebrow">Lineage</span>
          <h2>Metric Source Trace</h2>
        </div>
        <FileSearch size={20} />
      </div>
      <div className="trace-grid">
        {traceRows.map((row) => (
          <article className="trace-card" key={row.metric}>
            <span>{row.metric}</span>
            <strong>{row.view}</strong>
            <small>{row.source}</small>
            <em>{row.lineage}</em>
          </article>
        ))}
      </div>
      <div className="source-note">
        <AlertTriangle size={18} />
        <span>Guest names and raw OCR text are restricted. Chat will query approved views and semantic metadata only.</span>
      </div>
    </section>
  );
}

export default function Home() {
  const [active, setActive] = useState<SectionKey>("overview");
  const [data, setData] = useState<DashboardData>(fallbackDashboardData);
  const [mode, setMode] = useState<"sample" | "api">("sample");
  const [uploadMessage, setUploadMessage] = useState<string>("Ready for PDF upload");

  useEffect(() => {
    loadDashboardData().then((loaded) => {
      setData(loaded);
      setMode(loaded === fallbackDashboardData ? "sample" : "api");
    });
  }, []);

  const pageTitle = useMemo(() => navItems.find((item) => item.key === active)?.label ?? "Overview", [active]);

  async function handleUpload(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    if (!file) return;

    setUploadMessage(`Uploading ${file.name}...`);
    const body = new FormData();
    body.append("file", file);

    try {
      const response = await fetch(`${process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8000"}/api/v1/ingestion/upload`, {
        method: "POST",
        body
      });
      if (!response.ok) throw new Error("Upload failed");
      const result = await response.json();
      setUploadMessage(`${result.status}: ${result.report_type} at ${result.confidence}% confidence`);
      setData(await loadDashboardData());
      setMode("api");
    } catch {
      setUploadMessage("API unavailable. The dashboard is still running with sample data.");
    }
  }

  return (
    <main className="app-shell">
      <aside className="sidebar">
        <div className="brand">
          <span>B</span>
          <div>
            <strong>Bira</strong>
            <small>Hotel PDF Intelligence</small>
          </div>
        </div>
        <nav aria-label="Bira sections">
          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <button className={active === item.key ? "active" : ""} key={item.key} onClick={() => setActive(item.key)} type="button">
                <Icon size={18} />
                <span>{item.label}</span>
              </button>
            );
          })}
        </nav>
      </aside>

      <section className="workspace">
        <header className="topbar">
          <div>
            <span className="eyebrow">{mode === "api" ? "Live Postgres Data" : "Sanitized Sample Data"}</span>
            <h1>{pageTitle}</h1>
          </div>
          <div className="top-actions">
            <span className="upload-message">{uploadMessage}</span>
            <StatusBadge status={mode === "api" ? "api" : "sample"} />
          </div>
        </header>

        {active === "overview" && <OverviewSection data={data} />}
        {active === "revenue" && <RevenueSection rows={data.dailyRevenue} />}
        {active === "occupancy" && <OccupancySection occupancy={data.occupancy} rooms={data.roomPerformance} />}
        {active === "tax" && <TaxSection data={data} />}
        {active === "quality" && <QualitySection events={data.qualityEvents} />}
        {active === "ingestion" && <IngestionSection data={data} onUpload={handleUpload} />}
        {active === "trace" && <SourceTraceSection data={data} />}
      </section>
    </main>
  );
}
