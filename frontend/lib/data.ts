export type Overview = {
  total_revenue: number;
  room_revenue: number;
  total_payments: number;
  total_tax: number;
  rooms_rented: number;
  occupancy_rate: number;
  average_daily_rate: number;
  data_quality_score: number;
  latest_report_month: string | null;
};

export type DailyRevenue = {
  business_date: string;
  room_rental: number;
  misc: number;
  tax: number;
  total_charges: number;
  cash: number;
  credit: number;
  accounts_receivable: number;
  total_payments: number;
  rooms_rented: number;
};

export type Occupancy = {
  report_month: string;
  days: number;
  total_rooms: number;
  occupancy_rate: number;
  average_daily_rate: number;
  room_rental: number;
  tax_exempt_room_rental: number;
};

export type RoomPerformance = {
  room_number: string;
  room_description: string;
  number_days_occupied: number;
  percent_occupied: number;
  average_daily_rate: number;
  total_room_rental: number;
  total_guests: number;
  adr_per_guest: number;
};

export type TaxExempt = {
  business_date: string;
  tax_type: string;
  room_revenue_count: number;
  revenue: number;
  guest_hash: string;
};

export type QualityEvent = {
  event_type: string;
  severity: string;
  entity_type: string;
  entity_key: string;
  message: string;
  metadata: Record<string, unknown>;
  created_at: string;
};

export type IngestionRun = {
  id: number;
  original_filename: string;
  sha256_hash: string;
  report_type: string;
  report_period_start: string | null;
  report_period_end: string | null;
  classification_confidence: number;
  status: string;
  message: string;
  started_at: string;
  completed_at: string | null;
};

export type DashboardData = {
  overview: Overview;
  dailyRevenue: DailyRevenue[];
  occupancy: Occupancy[];
  roomPerformance: RoomPerformance[];
  taxExempt: TaxExempt[];
  qualityEvents: QualityEvent[];
  ingestionRuns: IngestionRun[];
};

const apiBaseUrl = process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8000";

async function getJson<T>(path: string): Promise<T> {
  const response = await fetch(`${apiBaseUrl}/api/v1${path}`, { cache: "no-store" });
  if (!response.ok) {
    throw new Error(`API request failed: ${path}`);
  }
  return response.json();
}

function numberize<T extends Record<string, unknown>>(row: T): T {
  return Object.fromEntries(
    Object.entries(row).map(([key, value]) => {
      if (typeof value === "string" && /^-?\d+(\.\d+)?$/.test(value)) {
        return [key, Number(value)];
      }
      return [key, value];
    })
  ) as T;
}

export async function loadDashboardData(): Promise<DashboardData> {
  try {
    const [overview, dailyRevenue, occupancy, roomPerformance, taxExempt, qualityEvents, ingestionRuns] =
      await Promise.all([
        getJson<Overview>("/dashboard/overview"),
        getJson<DailyRevenue[]>("/revenue/daily"),
        getJson<Occupancy[]>("/occupancy"),
        getJson<RoomPerformance[]>("/rooms/performance"),
        getJson<TaxExempt[]>("/tax-exempt"),
        getJson<QualityEvent[]>("/data-quality"),
        getJson<IngestionRun[]>("/ingestion/runs")
      ]);

    return {
      overview: numberize(overview),
      dailyRevenue: dailyRevenue.map(numberize),
      occupancy: occupancy.map(numberize),
      roomPerformance: roomPerformance.map(numberize),
      taxExempt: taxExempt.map(numberize),
      qualityEvents,
      ingestionRuns: ingestionRuns.map(numberize)
    };
  } catch {
    return fallbackDashboardData;
  }
}

export const fallbackDashboardData: DashboardData = {
  overview: {
    total_revenue: 897377.82,
    room_revenue: 864922.9,
    total_payments: 873647.02,
    total_tax: 57756.42,
    rooms_rented: 13890,
    occupancy_rate: 0.45,
    average_daily_rate: 70.16,
    data_quality_score: 88,
    latest_report_month: "2026-06-01"
  },
  dailyRevenue: [
    { business_date: "2025-06-01", room_rental: 1581.05, misc: 0, tax: 88.75, total_charges: 1669.8, cash: 392.43, credit: 940.84, accounts_receivable: 0, total_payments: 1333.27, rooms_rented: 27 },
    { business_date: "2025-06-02", room_rental: 1840.52, misc: 0, tax: 121.18, total_charges: 1961.7, cash: 702.47, credit: 1559.32, accounts_receivable: 0, total_payments: 2261.79, rooms_rented: 31 },
    { business_date: "2025-06-03", room_rental: 1752.51, misc: -18.67, tax: 117.21, total_charges: 1851.05, cash: 543.7, credit: 1020.83, accounts_receivable: 0, total_payments: 1564.53, rooms_rented: 31 },
    { business_date: "2025-06-04", room_rental: 2928.6, misc: 0, tax: 177.68, total_charges: 3106.28, cash: 902.01, credit: 1864.25, accounts_receivable: 0, total_payments: 2766.26, rooms_rented: 31 },
    { business_date: "2025-06-05", room_rental: 2267.56, misc: 0, tax: 183.92, total_charges: 2451.48, cash: 862.46, credit: 1440.82, accounts_receivable: 0, total_payments: 2303.28, rooms_rented: 32 },
    { business_date: "2025-07-01", room_rental: 2109.87, misc: 0, tax: 173, total_charges: 2282.87, cash: 1365.08, credit: 1280.39, accounts_receivable: 0, total_payments: 2645.47, rooms_rented: 36 },
    { business_date: "2025-07-02", room_rental: 2919.9, misc: 0, tax: 229.84, total_charges: 3149.74, cash: 712.6, credit: 1585.36, accounts_receivable: 0, total_payments: 2297.96, rooms_rented: 38 },
    { business_date: "2025-07-03", room_rental: 2906.37, misc: -120.01, tax: 243.82, total_charges: 3030.18, cash: 1174.95, credit: 3838.28, accounts_receivable: 0, total_payments: 5013.23, rooms_rented: 38 },
    { business_date: "2026-06-24", room_rental: 1532.91, misc: 0, tax: 100.87, total_charges: 1633.78, cash: 247.23, credit: 932.86, accounts_receivable: 0, total_payments: 1180.09, rooms_rented: 29 },
    { business_date: "2026-06-25", room_rental: 2305.44, misc: 0, tax: 152.99, total_charges: 2458.43, cash: 425.72, credit: 1586.97, accounts_receivable: 0, total_payments: 2012.69, rooms_rented: 33 },
    { business_date: "2026-06-26", room_rental: 1887.85, misc: 0, tax: 145.24, total_charges: 2033.09, cash: 462.52, credit: 1751.93, accounts_receivable: 0, total_payments: 2214.45, rooms_rented: 33 }
  ],
  occupancy: [
    { report_month: "2025-06-01", days: 30, total_rooms: 893, occupancy_rate: 0.3768, average_daily_rate: 70.19, room_rental: 60117.5, tax_exempt_room_rental: 25788.85 },
    { report_month: "2025-07-01", days: 31, total_rooms: 1125, occupancy_rate: 0.4594, average_daily_rate: 70.16, room_rental: 70454.33, tax_exempt_room_rental: 30890.1 },
    { report_month: "2025-08-01", days: 31, total_rooms: 1098, occupancy_rate: 0.4482, average_daily_rate: 69.78, room_rental: 68310.2, tax_exempt_room_rental: 29125.5 },
    { report_month: "2025-09-01", days: 30, total_rooms: 1042, occupancy_rate: 0.4384, average_daily_rate: 69.25, room_rental: 64788.91, tax_exempt_room_rental: 28644 },
    { report_month: "2025-10-01", days: 31, total_rooms: 1174, occupancy_rate: 0.4792, average_daily_rate: 70.68, room_rental: 71240.05, tax_exempt_room_rental: 33400.7 },
    { report_month: "2025-11-01", days: 30, total_rooms: 1138, occupancy_rate: 0.4683, average_daily_rate: 70.55, room_rental: 69588.77, tax_exempt_room_rental: 31988 },
    { report_month: "2025-12-01", days: 31, total_rooms: 1205, occupancy_rate: 0.4918, average_daily_rate: 71.22, room_rental: 73192.4, tax_exempt_room_rental: 34022.15 },
    { report_month: "2026-01-01", days: 31, total_rooms: 1054, occupancy_rate: 0.4302, average_daily_rate: 69.99, room_rental: 66410.14, tax_exempt_room_rental: 28455.4 },
    { report_month: "2026-02-01", days: 28, total_rooms: 948, occupancy_rate: 0.431, average_daily_rate: 69.41, room_rental: 59088.65, tax_exempt_room_rental: 25040.6 },
    { report_month: "2026-03-01", days: 31, total_rooms: 1102, occupancy_rate: 0.4498, average_daily_rate: 70.06, room_rental: 67554.38, tax_exempt_room_rental: 29220.2 },
    { report_month: "2026-04-01", days: 30, total_rooms: 1068, occupancy_rate: 0.4493, average_daily_rate: 69.81, room_rental: 65620.72, tax_exempt_room_rental: 27790.4 },
    { report_month: "2026-05-01", days: 31, total_rooms: 1159, occupancy_rate: 0.4731, average_daily_rate: 70.88, room_rental: 70180.92, tax_exempt_room_rental: 31250.75 },
    { report_month: "2026-06-01", days: 30, total_rooms: 1084, occupancy_rate: 0.464, average_daily_rate: 70.31, room_rental: 69341.13, tax_exempt_room_rental: 30210 }
  ],
  roomPerformance: [
    { room_number: "117", room_description: "NK1", number_days_occupied: 324, percent_occupied: 0.8852, average_daily_rate: 59.23, total_room_rental: 19190.47, total_guests: 324, adr_per_guest: 336.67 },
    { room_number: "111", room_description: "NK1 ADA", number_days_occupied: 300, percent_occupied: 0.8197, average_daily_rate: 59.26, total_room_rental: 17777.48, total_guests: 338, adr_per_guest: 54.03 },
    { room_number: "101", room_description: "NK1", number_days_occupied: 367, percent_occupied: 1.0027, average_daily_rate: 47.34, total_room_rental: 17374.18, total_guests: 464, adr_per_guest: 39.04 },
    { room_number: "122", room_description: "NQQ1", number_days_occupied: 183, percent_occupied: 0.5, average_daily_rate: 68.51, total_room_rental: 12536.84, total_guests: 184, adr_per_guest: 71.64 },
    { room_number: "102", room_description: "NQQ1", number_days_occupied: 160, percent_occupied: 0.4372, average_daily_rate: 66.31, total_room_rental: 10609.78, total_guests: 166, adr_per_guest: 66.31 },
    { room_number: "207", room_description: "NQQ1", number_days_occupied: 299, percent_occupied: 0.8169, average_daily_rate: 31.15, total_room_rental: 9315.17, total_guests: 299, adr_per_guest: 31.15 },
    { room_number: "100", room_description: "NQQ1", number_days_occupied: 281, percent_occupied: 0.7678, average_daily_rate: 22.54, total_room_rental: 6333.98, total_guests: 6650, adr_per_guest: 0.95 },
    { room_number: "107", room_description: "NK1 ADA", number_days_occupied: 210, percent_occupied: 0.5738, average_daily_rate: 5.79, total_room_rental: 1215.87, total_guests: 213, adr_per_guest: 6.05 }
  ],
  taxExempt: [
    { business_date: "2025-06-25", tax_type: "State 7.5%", room_revenue_count: 20, revenue: 7555.5, guest_hash: "guest_4d8f1a" },
    { business_date: "2025-07-03", tax_type: "State 7.5%", room_revenue_count: 3, revenue: 330, guest_hash: "guest_9ab321" },
    { business_date: "2025-10-07", tax_type: "State 7.5%", room_revenue_count: 38, revenue: 15400, guest_hash: "guest_f120ac" }
  ],
  qualityEvents: [
    { event_type: "duplicate_report_period", severity: "warning", entity_type: "report", entity_key: "monthly_report:2025-06", message: "A second export for the same report period should be reviewed before loading.", metadata: { action: "flagged_not_loaded" }, created_at: "2026-06-27T10:20:00Z" },
    { event_type: "long_stay_outlier", severity: "info", entity_type: "room_revenue", entity_key: "room:122:2025-09-13", message: "A 47-day stay is above the long-stay review threshold.", metadata: { number_of_days: 47 }, created_at: "2026-06-27T10:21:00Z" },
    { event_type: "occupancy_anomaly", severity: "warning", entity_type: "room_occupancy", entity_key: "room:101", message: "Room occupancy is above 100%; verify date range and room availability assumptions.", metadata: { percent_occupied: 1.0027 }, created_at: "2026-06-27T10:22:00Z" },
    { event_type: "low_ocr_confidence", severity: "info", entity_type: "page", entity_key: "sample_page_7", message: "OCR confidence dipped below the preferred threshold but remained parseable.", metadata: { ocr_confidence: 84.2 }, created_at: "2026-06-27T10:23:00Z" }
  ],
  ingestionRuns: [
    { id: 101, original_filename: "sample_monthly_report_redacted.pdf", sha256_hash: "sample-monthly-hash", report_type: "monthly_report", report_period_start: "2025-06-01", report_period_end: "2026-06-30", classification_confidence: 98.5, status: "loaded", message: "Sanitized demo monthly data loaded.", started_at: "2026-06-27T10:00:00Z", completed_at: "2026-06-27T10:01:00Z" },
    { id: 102, original_filename: "sample_occupancy_report_redacted.pdf", sha256_hash: "sample-occupancy-hash", report_type: "occupancy_report", report_period_start: "2025-06-26", report_period_end: "2026-06-26", classification_confidence: 97, status: "loaded", message: "Sanitized demo occupancy data loaded.", started_at: "2026-06-27T10:02:00Z", completed_at: "2026-06-27T10:03:00Z" },
    { id: 103, original_filename: "unknown_layout.pdf", sha256_hash: "unknown-demo-hash", report_type: "unknown", report_period_start: null, report_period_end: null, classification_confidence: 18, status: "quarantined", message: "Unknown report sent to quarantine.", started_at: "2026-06-27T10:04:00Z", completed_at: "2026-06-27T10:05:00Z" }
  ]
};
