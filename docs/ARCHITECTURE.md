# Bira Architecture

Bira is organized around one principle: every visible KPI should be traceable back to a source report, parser version, and validation state.

![Bira system architecture](assets/bira-system-architecture.svg)

## Runtime Components

- **Postgres:** source registration, semantic metadata, analytics facts, and shared dashboard views.
- **FastAPI:** dashboard API, ingestion upload endpoint, and future chat/API middleware.
- **OCR pipeline:** renders scanned PDFs and extracts text before report classification.
- **Next.js website:** the main product experience for analysis, ingestion status, source trace, and quality review.

## Data Flow

```mermaid
sequenceDiagram
  participant User
  participant Web as Bira Web
  participant API as FastAPI
  participant DB as Postgres
  participant OCR as OCR Pipeline

  User->>Web: Upload PDF
  Web->>API: POST /api/v1/ingestion/upload
  API->>DB: Register file hash
  API->>OCR: Extract text/pages
  OCR-->>API: Page text and confidence
  API->>API: Classify report type
  API->>DB: Store run, page lineage, quality events
  API-->>Web: Classification result
  Web->>API: Fetch dashboard endpoints
  API->>DB: Query mart views
  DB-->>API: KPI records
  API-->>Web: Dashboard data
```

## Design Choices

- Unknown PDFs are quarantined instead of loaded into analytics tables.
- Duplicate protection happens at file, report, and business-record levels.
- Outliers are retained with quality flags unless the record is truly duplicate or unparseable.
- Website and future Power BI use the same SQL views.
- Chat will use semantic metadata and approved views, not raw source text.

See [DIAGRAMS.md](DIAGRAMS.md) for the entity model, shared analytics flow, and quality gates.
