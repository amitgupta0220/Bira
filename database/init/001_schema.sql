CREATE SCHEMA IF NOT EXISTS ingestion;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS mart;
CREATE SCHEMA IF NOT EXISTS semantic;

CREATE TABLE ingestion.ingestion_file (
  id BIGSERIAL PRIMARY KEY,
  sha256_hash TEXT NOT NULL UNIQUE,
  original_filename TEXT NOT NULL,
  file_size_bytes BIGINT NOT NULL,
  page_count INTEGER,
  source_system TEXT NOT NULL DEFAULT 'local_upload',
  status TEXT NOT NULL DEFAULT 'registered',
  first_seen_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ingestion.ingestion_run (
  id BIGSERIAL PRIMARY KEY,
  file_id BIGINT NOT NULL REFERENCES ingestion.ingestion_file(id),
  report_type TEXT NOT NULL,
  report_period_start DATE,
  report_period_end DATE,
  parser_version TEXT NOT NULL DEFAULT 'unassigned',
  parser_signature TEXT,
  classification_confidence NUMERIC(5,2) NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending',
  message TEXT,
  started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  completed_at TIMESTAMPTZ
);

CREATE TABLE ingestion.extraction_page (
  id BIGSERIAL PRIMARY KEY,
  run_id BIGINT NOT NULL REFERENCES ingestion.ingestion_run(id),
  page_number INTEGER NOT NULL,
  ocr_text TEXT,
  ocr_confidence NUMERIC(5,2),
  image_path TEXT,
  UNIQUE (run_id, page_number)
);

CREATE TABLE ingestion.report_template (
  id BIGSERIAL PRIMARY KEY,
  report_type TEXT NOT NULL UNIQUE,
  display_name TEXT NOT NULL,
  description TEXT NOT NULL,
  required_signals TEXT[] NOT NULL DEFAULT '{}',
  parser_version TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE ingestion.parser_registry (
  id BIGSERIAL PRIMARY KEY,
  report_type TEXT NOT NULL,
  parser_name TEXT NOT NULL,
  parser_version TEXT NOT NULL,
  output_table TEXT NOT NULL,
  parser_signature TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE (report_type, parser_version)
);

CREATE TABLE ingestion.quarantine_record (
  id BIGSERIAL PRIMARY KEY,
  run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  reason_code TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'warning',
  payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ingestion.validation_rule (
  id BIGSERIAL PRIMARY KEY,
  rule_code TEXT NOT NULL UNIQUE,
  description TEXT NOT NULL,
  severity TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE staging.parsed_record (
  id BIGSERIAL PRIMARY KEY,
  run_id BIGINT NOT NULL REFERENCES ingestion.ingestion_run(id),
  report_type TEXT NOT NULL,
  target_table TEXT NOT NULL,
  source_page_number INTEGER,
  natural_key TEXT NOT NULL,
  record_hash TEXT NOT NULL,
  payload JSONB NOT NULL,
  parse_confidence NUMERIC(5,2),
  validation_status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (run_id, record_hash)
);

CREATE TABLE mart.dim_hotel (
  id BIGSERIAL PRIMARY KEY,
  source_key TEXT NOT NULL UNIQUE,
  hotel_name TEXT NOT NULL,
  address_line TEXT,
  city TEXT,
  state_code TEXT,
  postal_code TEXT
);

CREATE TABLE mart.dim_room (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  room_number TEXT NOT NULL,
  room_description TEXT,
  is_accessible BOOLEAN NOT NULL DEFAULT FALSE,
  UNIQUE (hotel_id, room_number)
);

CREATE TABLE mart.dim_guest_anonymized (
  id BIGSERIAL PRIMARY KEY,
  guest_hash TEXT NOT NULL UNIQUE,
  first_seen_date DATE,
  last_seen_date DATE
);

CREATE TABLE mart.dim_report_file (
  id BIGSERIAL PRIMARY KEY,
  ingestion_file_id BIGINT NOT NULL REFERENCES ingestion.ingestion_file(id),
  report_type TEXT NOT NULL,
  report_period_start DATE,
  report_period_end DATE,
  source_filename TEXT NOT NULL,
  UNIQUE (ingestion_file_id, report_type, report_period_start, report_period_end)
);

CREATE TABLE mart.fact_daily_financials (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  business_date DATE NOT NULL,
  opening_balance NUMERIC(14,2),
  room_rental NUMERIC(14,2) NOT NULL DEFAULT 0,
  telephone NUMERIC(14,2) NOT NULL DEFAULT 0,
  misc NUMERIC(14,2) NOT NULL DEFAULT 0,
  tax NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_charges NUMERIC(14,2) NOT NULL DEFAULT 0,
  cash NUMERIC(14,2) NOT NULL DEFAULT 0,
  credit NUMERIC(14,2) NOT NULL DEFAULT 0,
  accounts_receivable NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_payments NUMERIC(14,2) NOT NULL DEFAULT 0,
  closing_balance NUMERIC(14,2),
  rooms_rented INTEGER,
  ocr_confidence NUMERIC(5,2),
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE
);

CREATE TABLE mart.fact_monthly_summary (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  report_month DATE NOT NULL,
  days INTEGER NOT NULL,
  room_rental NUMERIC(14,2) NOT NULL DEFAULT 0,
  misc NUMERIC(14,2) NOT NULL DEFAULT 0,
  tax NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_charges NUMERIC(14,2) NOT NULL DEFAULT 0,
  cash NUMERIC(14,2) NOT NULL DEFAULT 0,
  credit NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_payments NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_rooms INTEGER NOT NULL DEFAULT 0,
  occupancy_rate NUMERIC(7,4) NOT NULL DEFAULT 0,
  average_daily_rate NUMERIC(14,2) NOT NULL DEFAULT 0,
  tax_exempt_room_rental NUMERIC(14,2) NOT NULL DEFAULT 0,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE,
  UNIQUE (hotel_id, report_month)
);

CREATE TABLE mart.fact_yearly_summary (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  report_year INTEGER NOT NULL,
  room_rental NUMERIC(14,2) NOT NULL DEFAULT 0,
  misc NUMERIC(14,2) NOT NULL DEFAULT 0,
  tax NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_charges NUMERIC(14,2) NOT NULL DEFAULT 0,
  cash NUMERIC(14,2) NOT NULL DEFAULT 0,
  credit NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_payments NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_rooms INTEGER NOT NULL DEFAULT 0,
  occupancy_rate NUMERIC(7,4) NOT NULL DEFAULT 0,
  average_daily_rate NUMERIC(14,2) NOT NULL DEFAULT 0,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE,
  UNIQUE (hotel_id, report_year)
);

CREATE TABLE mart.fact_room_occupancy (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  room_id BIGINT REFERENCES mart.dim_room(id),
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  room_number TEXT NOT NULL,
  room_description TEXT,
  number_days_occupied INTEGER NOT NULL DEFAULT 0,
  percent_occupied NUMERIC(7,4) NOT NULL DEFAULT 0,
  average_daily_rate NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_room_rental NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_guests INTEGER NOT NULL DEFAULT 0,
  adr_per_guest NUMERIC(14,2) NOT NULL DEFAULT 0,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE,
  UNIQUE (hotel_id, period_start, period_end, room_number)
);

CREATE TABLE mart.fact_room_revenue (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  room_id BIGINT REFERENCES mart.dim_room(id),
  room_number TEXT NOT NULL,
  stay_date DATE NOT NULL,
  guest_hash TEXT NOT NULL,
  number_of_days INTEGER NOT NULL,
  revenue NUMERIC(14,2) NOT NULL,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE
);

CREATE TABLE mart.fact_tax_exempt_revenue (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  tax_type TEXT NOT NULL,
  business_date DATE NOT NULL,
  guest_hash TEXT NOT NULL,
  guest_number TEXT,
  room_revenue_count INTEGER NOT NULL DEFAULT 0,
  revenue NUMERIC(14,2) NOT NULL DEFAULT 0,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE
);

CREATE TABLE mart.fact_accounts_receivable (
  id BIGSERIAL PRIMARY KEY,
  hotel_id BIGINT NOT NULL REFERENCES mart.dim_hotel(id),
  period_type TEXT NOT NULL,
  period_start DATE NOT NULL,
  payment_method TEXT NOT NULL,
  previous_balance NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_charges NUMERIC(14,2) NOT NULL DEFAULT 0,
  discount NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_net NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_payments NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_adjustment NUMERIC(14,2) NOT NULL DEFAULT 0,
  balance NUMERIC(14,2) NOT NULL DEFAULT 0,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  record_hash TEXT NOT NULL UNIQUE
);

CREATE TABLE mart.fact_data_quality_event (
  id BIGSERIAL PRIMARY KEY,
  source_run_id BIGINT REFERENCES ingestion.ingestion_run(id),
  severity TEXT NOT NULL,
  event_type TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_key TEXT,
  message TEXT NOT NULL,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE semantic.metric_catalog (
  metric_key TEXT PRIMARY KEY,
  display_name TEXT NOT NULL,
  description TEXT NOT NULL,
  formula_sql TEXT NOT NULL,
  unit TEXT NOT NULL,
  default_aggregation TEXT NOT NULL,
  source_view TEXT NOT NULL,
  allowed_filters TEXT[] NOT NULL DEFAULT '{}',
  example_questions TEXT[] NOT NULL DEFAULT '{}'
);

CREATE TABLE semantic.field_catalog (
  table_name TEXT NOT NULL,
  field_name TEXT NOT NULL,
  display_name TEXT NOT NULL,
  business_definition TEXT NOT NULL,
  data_classification TEXT NOT NULL DEFAULT 'internal',
  allowed_for_chat BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (table_name, field_name)
);

CREATE TABLE semantic.business_glossary (
  term TEXT PRIMARY KEY,
  canonical_metric_key TEXT REFERENCES semantic.metric_catalog(metric_key),
  definition TEXT NOT NULL,
  synonyms TEXT[] NOT NULL DEFAULT '{}'
);

CREATE TABLE semantic.query_examples (
  id BIGSERIAL PRIMARY KEY,
  natural_language TEXT NOT NULL,
  intent_key TEXT NOT NULL,
  sql_template TEXT NOT NULL,
  approved_for_chat BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE semantic.access_policy (
  object_name TEXT PRIMARY KEY,
  object_type TEXT NOT NULL,
  access_level TEXT NOT NULL,
  policy_notes TEXT NOT NULL
);

CREATE OR REPLACE VIEW mart.v_dashboard_overview AS
WITH quality AS (
  SELECT
    COUNT(*) FILTER (WHERE severity = 'error') AS error_count,
    COUNT(*) FILTER (WHERE severity = 'warning') AS warning_count,
    COUNT(*) AS total_events
  FROM mart.fact_data_quality_event
),
latest_month AS (
  SELECT MAX(report_month) AS report_month FROM mart.fact_monthly_summary
)
SELECT
  COALESCE(SUM(ms.total_charges), 0)::NUMERIC(14,2) AS total_revenue,
  COALESCE(SUM(ms.room_rental), 0)::NUMERIC(14,2) AS room_revenue,
  COALESCE(SUM(ms.total_payments), 0)::NUMERIC(14,2) AS total_payments,
  COALESCE(SUM(ms.tax), 0)::NUMERIC(14,2) AS total_tax,
  COALESCE(SUM(ms.total_rooms), 0)::INTEGER AS rooms_rented,
  COALESCE(AVG(ms.occupancy_rate), 0)::NUMERIC(7,4) AS occupancy_rate,
  COALESCE(AVG(ms.average_daily_rate), 0)::NUMERIC(14,2) AS average_daily_rate,
  (100 - LEAST(60, COALESCE(q.error_count, 0) * 15) - LEAST(30, COALESCE(q.warning_count, 0) * 3))::INTEGER AS data_quality_score,
  lm.report_month AS latest_report_month
FROM mart.fact_monthly_summary ms
CROSS JOIN quality q
CROSS JOIN latest_month lm
GROUP BY q.error_count, q.warning_count, lm.report_month;

CREATE OR REPLACE VIEW mart.v_daily_revenue AS
SELECT
  business_date,
  room_rental,
  misc,
  tax,
  total_charges,
  cash,
  credit,
  accounts_receivable,
  total_payments,
  rooms_rented
FROM mart.fact_daily_financials
ORDER BY business_date;

CREATE OR REPLACE VIEW mart.v_occupancy AS
SELECT
  report_month,
  days,
  total_rooms,
  occupancy_rate,
  average_daily_rate,
  room_rental,
  tax_exempt_room_rental
FROM mart.fact_monthly_summary
ORDER BY report_month;

CREATE OR REPLACE VIEW mart.v_room_performance AS
SELECT
  room_number,
  room_description,
  number_days_occupied,
  percent_occupied,
  average_daily_rate,
  total_room_rental,
  total_guests,
  adr_per_guest
FROM mart.fact_room_occupancy
ORDER BY total_room_rental DESC;

CREATE OR REPLACE VIEW mart.v_tax_exempt AS
SELECT
  business_date,
  tax_type,
  room_revenue_count,
  revenue,
  guest_hash
FROM mart.fact_tax_exempt_revenue
ORDER BY business_date;

CREATE OR REPLACE VIEW mart.v_data_quality AS
SELECT
  event_type,
  severity,
  entity_type,
  entity_key,
  message,
  metadata,
  created_at
FROM mart.fact_data_quality_event
ORDER BY created_at DESC;

CREATE OR REPLACE VIEW mart.v_powerbi_monthly_model AS
SELECT
  ms.report_month,
  ms.days,
  ms.room_rental,
  ms.misc,
  ms.tax,
  ms.total_charges,
  ms.cash,
  ms.credit,
  ms.total_payments,
  ms.total_rooms,
  ms.occupancy_rate,
  ms.average_daily_rate,
  ms.tax_exempt_room_rental
FROM mart.fact_monthly_summary ms;
