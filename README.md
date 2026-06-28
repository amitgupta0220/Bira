# Bira

Bira is a hotel PDF intelligence platform. It turns scanned hotel reports into trusted analytics by classifying PDFs, extracting report data, checking duplicates and outliers, storing clean facts in Postgres, and presenting the result in a polished web dashboard.

The first version is designed as a local GitHub showcase. The website is the primary product experience, and Power BI can later connect to the same Postgres views used by the API and dashboard.

![Bira dashboard mockup](docs/assets/bira-dashboard-overview.svg)

## System Design

![Bira system architecture](docs/assets/bira-system-architecture.svg)

Bira separates messy PDF extraction from trusted analytics. The ingestion service handles OCR, classification, duplicate checks, staging, and quarantine. Postgres stores lineage, clean marts, and semantic metadata. FastAPI exposes the approved analytics layer to the website, and Power BI can later connect to the same views.

More diagrams are available in [docs/DIAGRAMS.md](docs/DIAGRAMS.md):

- Entity model
- Shared website and Power BI analytics flow
- Quality gates
- Ingestion pipeline

Local setup details and troubleshooting are in [docs/LOCAL_SETUP.md](docs/LOCAL_SETUP.md).

## Why Bira Exists

Hotel teams often have valuable data trapped in static PDF exports: room revenue, occupancy, ADR, tax-exempt revenue, payments, deposits, accounts receivable, and room-level performance. Bira creates a repeatable pipeline so those reports become auditable analytics instead of one-off spreadsheets.

Current supported report families:

- Monthly Report
- Yearly Report
- Occupancy Report
- Room Revenue Report
- Tax Exempt Report
- Unknown reports are quarantined for review

## Architecture

```mermaid
flowchart LR
  A["PDF upload or raw folder"] --> B["File registration and SHA-256 duplicate check"]
  B --> C["PDF render and OCR"]
  C --> D["Report classification"]
  D --> E{"Known template?"}
  E -->|Yes| F["Parser and staging records"]
  E -->|No| G["Quarantine"]
  F --> H["Validation and outlier checks"]
  H --> I["Postgres marts and semantic catalog"]
  I --> J["FastAPI"]
  J --> K["Bira web dashboard"]
  I --> L["Future Power BI model"]
  I --> M["Future chat layer"]
```

## What Is Implemented

- Docker Compose for Postgres, FastAPI, OCR dependencies, and Next.js.
- Postgres schemas for ingestion metadata, analytics facts/dimensions, quality events, and semantic chat metadata.
- Shared analytics views for the website and future Power BI.
- FastAPI endpoints for overview, revenue, occupancy, room performance, tax exempt data, data quality, and ingestion runs.
- Upload endpoint that registers PDFs, checks file duplicates, extracts/OCRs text when available, classifies report type, and quarantines unknown layouts.
- Next.js dashboard with Overview, Revenue, Occupancy, Tax Exempt, Data Quality, Ingestion, and Source Trace views.
- Unit tests for classification, parsing, duplicate keys, anonymization, and validation rules.
- Sanitized sample seed data. Real PDFs and real guest names are excluded by `.gitignore`.

## Quickstart

### Option A: Docker Stack

1. Copy environment defaults:

   ```bash
   cp .env.example .env
   ```

2. Start the stack:

   ```bash
   docker compose up --build
   ```

3. Open the app:

   - Website: http://localhost:3000
   - API health: http://localhost:8000/health
   - API docs: http://localhost:8000/docs

### Option B: Local Virtual Environment

This path runs the backend in `.venv` and the frontend from `frontend/node_modules`.

```bash
cp .env.example .env
make setup
make api
```

In a second terminal:

```bash
make web
```

If package installation fails, check that your machine has internet access for PyPI and npm.

### Tests

Run backend unit tests locally:

   ```bash
   make test
   ```

## Privacy And Sample Data

Real hotel PDFs may contain guest names and operational details. Bira keeps raw PDFs under `data/raw/`, which is ignored by Git. Public sample data is anonymized or synthetic, and guest identity is represented with stable hashes only.

## Dashboard Screenshots

The dashboard is intentionally built to be screenshot-friendly for GitHub:

- Overview: KPI cards, revenue trend, payment signal
- Ingestion: upload state and classification timeline
- Data Quality: duplicate/outlier/validation events
- Source Trace: metric lineage back to report type and table

See [docs/screenshots/README.md](docs/screenshots/README.md) for the capture checklist.

## Power BI Compatibility

Power BI should connect to Postgres views under `mart`, especially:

- `mart.v_dashboard_overview`
- `mart.v_daily_revenue`
- `mart.v_occupancy`
- `mart.v_room_performance`
- `mart.v_tax_exempt`
- `mart.v_powerbi_monthly_model`

The same KPI definitions are stored in `semantic.metric_catalog`, so Power BI, API responses, and the future chat layer can use one shared business vocabulary.

## Future Chat Layer

The database already includes a semantic layer:

- `semantic.metric_catalog`
- `semantic.field_catalog`
- `semantic.business_glossary`
- `semantic.query_examples`
- `semantic.access_policy`

The future chat feature should query approved views and templates only. It should not query raw OCR text or unrestricted guest-level fields.
