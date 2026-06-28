# Data Model

The database is split into five schemas.

## `ingestion`

Tracks file registration, classification, parser templates, page extraction, validation rules, and quarantine.

Important tables:

- `ingestion_file`
- `ingestion_run`
- `extraction_page`
- `report_template`
- `parser_registry`
- `quarantine_record`
- `validation_rule`

## `staging`

Holds parser output before it is promoted into clean fact tables.

Important tables:

- `parsed_record`

## `mart`

Stores clean analytics tables and shared views used by the website and Power BI.

Important tables:

- `dim_hotel`
- `dim_room`
- `dim_guest_anonymized`
- `dim_report_file`
- `fact_daily_financials`
- `fact_monthly_summary`
- `fact_yearly_summary`
- `fact_room_occupancy`
- `fact_room_revenue`
- `fact_tax_exempt_revenue`
- `fact_accounts_receivable`
- `fact_data_quality_event`

Important views:

- `v_dashboard_overview`
- `v_daily_revenue`
- `v_occupancy`
- `v_room_performance`
- `v_tax_exempt`
- `v_data_quality`
- `v_powerbi_monthly_model`

## `semantic`

Prepares Bira for future natural-language querying.

Important tables:

- `metric_catalog`
- `field_catalog`
- `business_glossary`
- `query_examples`
- `access_policy`

## Duplicate Controls

- File duplicates use `ingestion_file.sha256_hash`.
- Report duplicates use report type, hotel, period, page count, and parser signature.
- Record duplicates use stable natural keys saved as `record_hash`.
- Final fact tables enforce unique record hashes so duplicate rows are rejected even if application logic misses them.
