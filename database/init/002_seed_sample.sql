INSERT INTO mart.dim_hotel (source_key, hotel_name, address_line, city, state_code, postal_code)
VALUES ('regency-inn-pensacola', 'Regency Inn - Pensacola', '7051 Pensacola Blvd', 'Pensacola', 'FL', '32505')
ON CONFLICT (source_key) DO NOTHING;

INSERT INTO ingestion.report_template (report_type, display_name, description, required_signals, parser_version)
VALUES
  ('monthly_report', 'Monthly Report', 'Daily charges, payments, occupancy, tax, billing, deposits, and AR summaries by month.', ARRAY['Monthly Report For', 'Month:', 'Month''s Charges'], 'v1'),
  ('yearly_report', 'Yearly Report', 'Monthly annual summaries with tax, occupancy, deposits, and AR blocks by year.', ARRAY['Yearly Report For', 'Year:', 'Year''s Charges'], 'v1'),
  ('occupancy_report', 'Occupancy Report', 'Room-level occupancy and ADR summary by room number.', ARRAY['Occupancy Report', 'Summary by Room Number'], 'v1'),
  ('room_revenue_report', 'Room Revenue Report', 'Room-level revenue rows grouped by room number.', ARRAY['Room Revenue Report', 'Room number:'], 'v1'),
  ('tax_exempt_report', 'Tax Exempt Report', 'Tax-exempt guest revenue rows by date and guest number.', ARRAY['Tax Exempt Report', 'Tax Type'], 'v1')
ON CONFLICT (report_type) DO NOTHING;

INSERT INTO ingestion.parser_registry (report_type, parser_name, parser_version, output_table, parser_signature)
VALUES
  ('monthly_report', 'MonthlyReportParser', 'v1', 'mart.fact_daily_financials, mart.fact_monthly_summary', 'monthly-report-v1'),
  ('yearly_report', 'YearlyReportParser', 'v1', 'mart.fact_yearly_summary', 'yearly-report-v1'),
  ('occupancy_report', 'OccupancyReportParser', 'v1', 'mart.fact_room_occupancy', 'occupancy-report-v1'),
  ('room_revenue_report', 'RoomRevenueReportParser', 'v1', 'mart.fact_room_revenue', 'room-revenue-report-v1'),
  ('tax_exempt_report', 'TaxExemptReportParser', 'v1', 'mart.fact_tax_exempt_revenue', 'tax-exempt-report-v1')
ON CONFLICT (report_type, parser_version) DO NOTHING;

INSERT INTO ingestion.validation_rule (rule_code, description, severity)
VALUES
  ('duplicate_file_hash', 'Exact same PDF hash was already registered.', 'warning'),
  ('duplicate_report_period', 'A report with the same hotel, report type, and period was already loaded.', 'warning'),
  ('duplicate_record_key', 'A business row generated a record key that already exists.', 'warning'),
  ('low_ocr_confidence', 'OCR confidence is below the loading threshold.', 'warning'),
  ('unknown_report_type', 'Report layout does not match known templates.', 'error'),
  ('balance_mismatch', 'Charges and payments do not reconcile with balances.', 'warning'),
  ('extreme_adr', 'Average daily rate is outside expected hotel thresholds.', 'warning'),
  ('long_stay_outlier', 'Stay length is unusually long and should be reviewed.', 'info')
ON CONFLICT (rule_code) DO NOTHING;

INSERT INTO ingestion.ingestion_file (sha256_hash, original_filename, file_size_bytes, page_count, status)
VALUES
  ('sample-monthly-hash', 'sample_monthly_report_redacted.pdf', 1475233, 26, 'loaded'),
  ('sample-yearly-hash', 'sample_yearly_report_redacted.pdf', 375670, 10, 'loaded'),
  ('sample-occupancy-hash', 'sample_occupancy_report_redacted.pdf', 143561, 3, 'loaded')
ON CONFLICT (sha256_hash) DO NOTHING;

INSERT INTO ingestion.ingestion_run (file_id, report_type, report_period_start, report_period_end, parser_version, parser_signature, classification_confidence, status, completed_at, message)
SELECT id, 'monthly_report', DATE '2025-06-01', DATE '2026-06-30', 'v1', 'monthly-report-v1', 98.50, 'loaded', now(), 'Sanitized demo monthly data loaded.'
FROM ingestion.ingestion_file WHERE sha256_hash = 'sample-monthly-hash'
ON CONFLICT DO NOTHING;

INSERT INTO ingestion.ingestion_run (file_id, report_type, report_period_start, report_period_end, parser_version, parser_signature, classification_confidence, status, completed_at, message)
SELECT id, 'occupancy_report', DATE '2025-06-26', DATE '2026-06-26', 'v1', 'occupancy-report-v1', 97.00, 'loaded', now(), 'Sanitized demo occupancy data loaded.'
FROM ingestion.ingestion_file WHERE sha256_hash = 'sample-occupancy-hash'
ON CONFLICT DO NOTHING;

INSERT INTO mart.fact_monthly_summary (
  hotel_id, report_month, days, room_rental, misc, tax, total_charges, cash, credit,
  total_payments, total_rooms, occupancy_rate, average_daily_rate, tax_exempt_room_rental, record_hash
)
SELECT h.id, x.report_month, x.days, x.room_rental, x.misc, x.tax, x.total_charges, x.cash, x.credit,
  x.total_payments, x.total_rooms, x.occupancy_rate, x.average_daily_rate, x.tax_exempt_room_rental, x.record_hash
FROM mart.dim_hotel h
CROSS JOIN (
  VALUES
    (DATE '2025-06-01', 30, 60117.50, -5362.17, 3620.70, 58376.03, 15585.04, 42445.54, 58030.58, 893, 0.3768, 70.19, 25788.85, 'monthly-2025-06'),
    (DATE '2025-07-01', 31, 70454.33, -3652.02, 4895.11, 71697.42, 20390.20, 51180.12, 71570.32, 1125, 0.4594, 70.16, 30890.10, 'monthly-2025-07'),
    (DATE '2025-08-01', 31, 68310.20, -2440.00, 4750.18, 70620.38, 18402.55, 49300.10, 67702.65, 1098, 0.4482, 69.78, 29125.50, 'monthly-2025-08'),
    (DATE '2025-09-01', 30, 64788.91, -1899.44, 4389.20, 67278.67, 17220.40, 47211.01, 64431.41, 1042, 0.4384, 69.25, 28644.00, 'monthly-2025-09'),
    (DATE '2025-10-01', 31, 71240.05, -2210.12, 5010.80, 74040.73, 19344.88, 53890.30, 73235.18, 1174, 0.4792, 70.68, 33400.70, 'monthly-2025-10'),
    (DATE '2025-11-01', 30, 69588.77, -2015.00, 4901.31, 72475.08, 18110.44, 52210.33, 70320.77, 1138, 0.4683, 70.55, 31988.00, 'monthly-2025-11'),
    (DATE '2025-12-01', 31, 73192.40, -1690.55, 5231.77, 76733.62, 20101.90, 54770.32, 74872.22, 1205, 0.4918, 71.22, 34022.15, 'monthly-2025-12'),
    (DATE '2026-01-01', 31, 66410.14, -1890.20, 4522.14, 69042.08, 17000.75, 49110.40, 66111.15, 1054, 0.4302, 69.99, 28455.40, 'monthly-2026-01'),
    (DATE '2026-02-01', 28, 59088.65, -1220.35, 3934.25, 61802.55, 14900.35, 43119.70, 58020.05, 948, 0.4310, 69.41, 25040.60, 'monthly-2026-02'),
    (DATE '2026-03-01', 31, 67554.38, -1480.90, 4699.80, 70773.28, 17882.11, 50330.75, 68212.86, 1102, 0.4498, 70.06, 29220.20, 'monthly-2026-03'),
    (DATE '2026-04-01', 30, 65620.72, -990.00, 4551.33, 69182.05, 16891.25, 49011.11, 65902.36, 1068, 0.4493, 69.81, 27790.40, 'monthly-2026-04'),
    (DATE '2026-05-01', 31, 70180.92, -690.44, 4970.49, 74460.97, 18720.00, 53012.85, 71732.85, 1159, 0.4731, 70.88, 31250.75, 'monthly-2026-05'),
    (DATE '2026-06-01', 30, 69341.13, -200.44, 4754.27, 73894.96, 29314.84, 46189.88, 75504.72, 1084, 0.4640, 70.31, 30210.00, 'monthly-2026-06')
) AS x(report_month, days, room_rental, misc, tax, total_charges, cash, credit, total_payments, total_rooms, occupancy_rate, average_daily_rate, tax_exempt_room_rental, record_hash)
WHERE h.source_key = 'regency-inn-pensacola'
ON CONFLICT (record_hash) DO NOTHING;

INSERT INTO mart.fact_daily_financials (
  hotel_id, business_date, opening_balance, room_rental, telephone, misc, tax, total_charges,
  cash, credit, accounts_receivable, total_payments, closing_balance, rooms_rented, ocr_confidence, record_hash
)
SELECT h.id, x.business_date, x.opening_balance, x.room_rental, 0, x.misc, x.tax, x.total_charges,
  x.cash, x.credit, 0, x.total_payments, x.closing_balance, x.rooms_rented, 96.50, x.record_hash
FROM mart.dim_hotel h
CROSS JOIN (
  VALUES
    (DATE '2025-06-01', 2513.20, 1581.05, 0.00, 88.75, 1669.80, 392.43, 940.84, 1333.27, 2849.73, 27, 'daily-2025-06-01'),
    (DATE '2025-06-02', 2849.73, 1840.52, 0.00, 121.18, 1961.70, 702.47, 1559.32, 2261.79, 2549.64, 31, 'daily-2025-06-02'),
    (DATE '2025-06-03', 2549.64, 1752.51, -18.67, 117.21, 1851.05, 543.70, 1020.83, 1564.53, 2836.16, 31, 'daily-2025-06-03'),
    (DATE '2025-06-04', 2836.16, 2928.60, 0.00, 177.68, 3106.28, 902.01, 1864.25, 2766.26, 3176.18, 31, 'daily-2025-06-04'),
    (DATE '2025-06-05', 3176.18, 2267.56, 0.00, 183.92, 2451.48, 862.46, 1440.82, 2303.28, 3324.38, 32, 'daily-2025-06-05'),
    (DATE '2025-07-01', 2858.65, 2109.87, 0.00, 173.00, 2282.87, 1365.08, 1280.39, 2645.47, 2496.05, 36, 'daily-2025-07-01'),
    (DATE '2025-07-02', 2496.05, 2919.90, 0.00, 229.84, 3149.74, 712.60, 1585.36, 2297.96, 3347.83, 38, 'daily-2025-07-02'),
    (DATE '2025-07-03', 3347.83, 2906.37, -120.01, 243.82, 3030.18, 1174.95, 3838.28, 5013.23, 1364.78, 38, 'daily-2025-07-03'),
    (DATE '2026-06-24', 888.30, 1532.91, 0.00, 100.87, 1633.78, 247.23, 932.86, 1180.09, 1341.99, 29, 'daily-2026-06-24'),
    (DATE '2026-06-25', 1341.99, 2305.44, 0.00, 152.99, 2458.43, 425.72, 1586.97, 2012.69, 1787.73, 33, 'daily-2026-06-25'),
    (DATE '2026-06-26', 1787.73, 1887.85, 0.00, 145.24, 2033.09, 462.52, 1751.93, 2214.45, 1606.37, 33, 'daily-2026-06-26')
) AS x(business_date, opening_balance, room_rental, misc, tax, total_charges, cash, credit, total_payments, closing_balance, rooms_rented, record_hash)
WHERE h.source_key = 'regency-inn-pensacola'
ON CONFLICT (record_hash) DO NOTHING;

INSERT INTO mart.dim_room (hotel_id, room_number, room_description, is_accessible)
SELECT h.id, x.room_number, x.room_description, x.is_accessible
FROM mart.dim_hotel h
CROSS JOIN (
  VALUES
    ('100', 'NQQ1', FALSE),
    ('101', 'NK1', FALSE),
    ('102', 'NQQ1', FALSE),
    ('107', 'NK1 ADA', TRUE),
    ('111', 'NK1 ADA', TRUE),
    ('117', 'NK1', FALSE),
    ('122', 'NQQ1', FALSE),
    ('207', 'NQQ1', FALSE)
) AS x(room_number, room_description, is_accessible)
WHERE h.source_key = 'regency-inn-pensacola'
ON CONFLICT (hotel_id, room_number) DO NOTHING;

INSERT INTO mart.fact_room_occupancy (
  hotel_id, room_id, period_start, period_end, room_number, room_description, number_days_occupied,
  percent_occupied, average_daily_rate, total_room_rental, total_guests, adr_per_guest, record_hash
)
SELECT h.id, r.id, DATE '2025-06-26', DATE '2026-06-26', x.room_number, x.room_description,
  x.number_days_occupied, x.percent_occupied, x.average_daily_rate, x.total_room_rental, x.total_guests, x.adr_per_guest, x.record_hash
FROM mart.dim_hotel h
JOIN (
  VALUES
    ('100', 'NQQ1', 281, 0.7678, 22.54, 6333.98, 6650, 0.95, 'room-occ-100'),
    ('101', 'NK1', 367, 1.0027, 47.34, 17374.18, 464, 39.04, 'room-occ-101'),
    ('102', 'NQQ1', 160, 0.4372, 66.31, 10609.78, 166, 66.31, 'room-occ-102'),
    ('107', 'NK1 ADA', 210, 0.5738, 5.79, 1215.87, 213, 6.05, 'room-occ-107'),
    ('111', 'NK1 ADA', 300, 0.8197, 59.26, 17777.48, 338, 54.03, 'room-occ-111'),
    ('117', 'NK1', 324, 0.8852, 59.23, 19190.47, 324, 336.67, 'room-occ-117'),
    ('122', 'NQQ1', 183, 0.5000, 68.51, 12536.84, 184, 71.64, 'room-occ-122'),
    ('207', 'NQQ1', 299, 0.8169, 31.15, 9315.17, 299, 31.15, 'room-occ-207')
) AS x(room_number, room_description, number_days_occupied, percent_occupied, average_daily_rate, total_room_rental, total_guests, adr_per_guest, record_hash)
  ON TRUE
LEFT JOIN mart.dim_room r ON r.hotel_id = h.id AND r.room_number = x.room_number
WHERE h.source_key = 'regency-inn-pensacola'
ON CONFLICT (record_hash) DO NOTHING;

INSERT INTO mart.dim_guest_anonymized (guest_hash, first_seen_date, last_seen_date)
VALUES
  ('guest_4d8f1a', DATE '2025-06-25', DATE '2026-06-25'),
  ('guest_9ab321', DATE '2025-07-03', DATE '2025-07-03'),
  ('guest_f120ac', DATE '2026-05-18', DATE '2026-06-09')
ON CONFLICT (guest_hash) DO NOTHING;

INSERT INTO mart.fact_room_revenue (hotel_id, room_id, room_number, stay_date, guest_hash, number_of_days, revenue, record_hash)
SELECT h.id, r.id, x.room_number, x.stay_date, x.guest_hash, x.number_of_days, x.revenue, x.record_hash
FROM mart.dim_hotel h
JOIN (
  VALUES
    ('100', DATE '2025-06-25', 'guest_4d8f1a', 188, 375.00, 'room-rev-100-a'),
    ('122', DATE '2025-07-03', 'guest_9ab321', 1, 150.00, 'room-rev-122-a'),
    ('122', DATE '2025-09-13', 'guest_f120ac', 47, 2961.00, 'room-rev-122-b'),
    ('207', DATE '2026-05-18', 'guest_f120ac', 1, 49.50, 'room-rev-207-a'),
    ('207', DATE '2026-06-09', 'guest_f120ac', 18, 1044.00, 'room-rev-207-b')
) AS x(room_number, stay_date, guest_hash, number_of_days, revenue, record_hash)
  ON TRUE
LEFT JOIN mart.dim_room r ON r.hotel_id = h.id AND r.room_number = x.room_number
WHERE h.source_key = 'regency-inn-pensacola'
ON CONFLICT (record_hash) DO NOTHING;

INSERT INTO mart.fact_tax_exempt_revenue (hotel_id, tax_type, business_date, guest_hash, guest_number, room_revenue_count, revenue, record_hash)
SELECT h.id, 'State 7.5%', x.business_date, x.guest_hash, x.guest_number, x.room_revenue_count, x.revenue, x.record_hash
FROM mart.dim_hotel h
CROSS JOIN (
  VALUES
    (DATE '2025-06-25', 'guest_4d8f1a', '31925', 20, 7555.50, 'tax-exempt-a'),
    (DATE '2025-07-03', 'guest_9ab321', '32160', 3, 330.00, 'tax-exempt-b'),
    (DATE '2025-10-07', 'guest_f120ac', '32640', 38, 15400.00, 'tax-exempt-c')
) AS x(business_date, guest_hash, guest_number, room_revenue_count, revenue, record_hash)
WHERE h.source_key = 'regency-inn-pensacola'
ON CONFLICT (record_hash) DO NOTHING;

INSERT INTO mart.fact_data_quality_event (severity, event_type, entity_type, entity_key, message, metadata)
VALUES
  ('warning', 'duplicate_report_period', 'report', 'monthly_report:2025-06', 'A second export for the same report period should be reviewed before loading.', '{"action":"flagged_not_loaded"}'),
  ('info', 'long_stay_outlier', 'room_revenue', 'room:122:2025-09-13', 'A 47-day stay is above the long-stay review threshold.', '{"number_of_days":47}'),
  ('warning', 'occupancy_anomaly', 'room_occupancy', 'room:101', 'Room occupancy is above 100%; verify date range and room availability assumptions.', '{"percent_occupied":1.0027}'),
  ('info', 'low_ocr_confidence', 'page', 'sample_page_7', 'OCR confidence dipped below the preferred threshold but remained parseable.', '{"ocr_confidence":84.2}')
ON CONFLICT DO NOTHING;

INSERT INTO semantic.metric_catalog (
  metric_key, display_name, description, formula_sql, unit, default_aggregation, source_view, allowed_filters, example_questions
)
VALUES
  ('total_revenue', 'Total Revenue', 'Total charges posted in the selected period.', 'SUM(total_charges)', 'currency', 'sum', 'mart.v_powerbi_monthly_model', ARRAY['report_month'], ARRAY['What was total revenue this year?', 'Show revenue by month.']),
  ('room_revenue', 'Room Revenue', 'Room rental revenue before non-room adjustments and payments.', 'SUM(room_rental)', 'currency', 'sum', 'mart.v_powerbi_monthly_model', ARRAY['report_month'], ARRAY['How much room revenue did we make in June?']),
  ('occupancy_rate', 'Occupancy Rate', 'Rooms rented divided by available room nights for the selected period.', 'AVG(occupancy_rate)', 'percent', 'average', 'mart.v_powerbi_monthly_model', ARRAY['report_month'], ARRAY['What was occupancy last month?']),
  ('adr', 'Average Daily Rate', 'Average room rental earned per rented room night.', 'AVG(average_daily_rate)', 'currency', 'average', 'mart.v_powerbi_monthly_model', ARRAY['report_month'], ARRAY['What was ADR by month?']),
  ('tax_exempt_revenue', 'Tax Exempt Revenue', 'Room revenue marked as tax exempt.', 'SUM(tax_exempt_room_rental)', 'currency', 'sum', 'mart.v_powerbi_monthly_model', ARRAY['report_month'], ARRAY['How much tax-exempt revenue did we have?'])
ON CONFLICT (metric_key) DO NOTHING;

INSERT INTO semantic.field_catalog (table_name, field_name, display_name, business_definition, data_classification, allowed_for_chat)
VALUES
  ('mart.fact_daily_financials', 'room_rental', 'Room Rental', 'Room revenue posted before tax and payment settlement.', 'internal', TRUE),
  ('mart.fact_daily_financials', 'credit', 'Credit Payments', 'Credit card payment amount posted for the business date.', 'internal', TRUE),
  ('mart.fact_room_revenue', 'guest_hash', 'Guest Hash', 'An anonymized stable guest identifier. Real names are not exposed.', 'anonymized', TRUE),
  ('mart.fact_tax_exempt_revenue', 'guest_number', 'Guest Number', 'Source guest number from the report; restricted from public demo views.', 'restricted', FALSE)
ON CONFLICT (table_name, field_name) DO NOTHING;

INSERT INTO semantic.business_glossary (term, canonical_metric_key, definition, synonyms)
VALUES
  ('ADR', 'adr', 'Average daily room rate.', ARRAY['average daily rate', 'avg daily rate', 'average rate']),
  ('Occupancy', 'occupancy_rate', 'Share of available room nights that were rented.', ARRAY['occupancy rate', 'rooms occupied']),
  ('Room Revenue', 'room_revenue', 'Revenue from room rental charges.', ARRAY['room rental', 'rental revenue'])
ON CONFLICT (term) DO NOTHING;

INSERT INTO semantic.query_examples (natural_language, intent_key, sql_template)
VALUES
  ('What was occupancy in June 2025?', 'occupancy_by_month', 'SELECT * FROM mart.v_occupancy WHERE report_month = $1'),
  ('Show room revenue by day.', 'daily_revenue', 'SELECT business_date, room_rental FROM mart.v_daily_revenue ORDER BY business_date'),
  ('Which rooms produced the most revenue?', 'room_performance', 'SELECT * FROM mart.v_room_performance ORDER BY total_room_rental DESC LIMIT 10')
ON CONFLICT DO NOTHING;

INSERT INTO semantic.access_policy (object_name, object_type, access_level, policy_notes)
VALUES
  ('mart.v_dashboard_overview', 'view', 'chat_allowed', 'Aggregate KPI view with no direct guest identifiers.'),
  ('mart.v_powerbi_monthly_model', 'view', 'bi_allowed', 'Shared monthly model for website and Power BI.'),
  ('mart.fact_room_revenue.guest_hash', 'field', 'anonymized', 'Stable hash only; no real guest names.'),
  ('ingestion.extraction_page.ocr_text', 'field', 'restricted', 'Raw OCR may contain sensitive source text and is not available to chat.')
ON CONFLICT (object_name) DO NOTHING;
