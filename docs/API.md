# API

Base URL:

```text
http://localhost:8000/api/v1
```

## Dashboard

- `GET /dashboard/overview`
- `GET /revenue/daily`
- `GET /occupancy`
- `GET /rooms/performance`
- `GET /tax-exempt`
- `GET /data-quality`

## Ingestion

- `POST /ingestion/upload`
- `GET /ingestion/runs`

Upload accepts a single PDF field named `file`.

Example:

```bash
curl -F "file=@data/raw/monthly_report.pdf" http://localhost:8000/api/v1/ingestion/upload
```

The ingestion endpoint registers the file, checks duplicate hash, extracts page text when possible, classifies report type, stores page lineage, and quarantines unknown layouts.
