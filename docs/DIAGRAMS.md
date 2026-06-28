# Bira Diagrams

These diagrams are designed for the README, GitHub screenshots, and project walkthroughs. They explain what Bira does, why each layer exists, and how the website and future Power BI model stay aligned.

## System Architecture

![Bira system architecture](assets/bira-system-architecture.svg)

Why this architecture:

- The ingestion service isolates PDF/OCR complexity from the website.
- Postgres keeps raw lineage, staging output, clean marts, and semantic metadata in one auditable place.
- FastAPI gives the website, future Power BI helper services, and future chat layer one shared access path.
- The website is the product showcase, while Power BI can later connect directly to the same marts.

## Entity Model

![Bira entity model](assets/bira-entity-model.svg)

Why this model:

- `ingestion` tables preserve source truth and parser history.
- `staging` records keep parser output before it becomes trusted analytics.
- `mart` facts and dimensions power dashboards and Power BI.
- `semantic` tables define KPI meaning for future chat and consistent reporting.

## Shared Analytics Flow

![Bira shared analytics flow](assets/bira-shared-analytics.svg)

Why this flow:

- KPI formulas live in database views and `semantic.metric_catalog`.
- The website and Power BI read the same approved analytics layer.
- Future chat can answer questions from approved views instead of raw OCR text.

## Quality Gates

![Bira quality gates](assets/bira-quality-gates.svg)

Why these gates:

- Duplicates are stopped before they pollute final facts.
- Unknown PDFs are quarantined instead of silently loaded.
- Outliers are retained with warnings so analysts can review them.
- Source trace makes every dashboard number explainable.
