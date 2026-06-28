# Testing Strategy

Bira tests the parts of the system that protect trust.

## Unit Tests

Run:

```bash
env PYTHONPATH=backend python3 -m unittest discover backend/tests
```

Covered areas:

- report classification
- money, percent, date, and room parsing
- guest anonymization
- file and business-key hashing
- duplicate fingerprint generation
- OCR confidence warnings
- balance mismatch warnings
- occupancy and ADR anomaly rules
- long-stay outlier rules

## Integration Tests To Add Next

- Ingest a sanitized sample PDF and verify final row counts.
- Re-ingest the same PDF and verify no duplicate facts are inserted.
- Ingest the same report with a different filename and verify report-period duplicate warnings.
- Ingest an unknown layout and verify quarantine.
- Verify API dashboard totals match SQL views.

## Frontend Tests To Add Next

- Dashboard loads sample data when the API is unavailable.
- Dashboard switches to API data when endpoints are available.
- Filters update charts and tables.
- Ingestion page displays loaded, duplicate, warning, and quarantined states.
- Data Quality page displays duplicate and outlier events clearly.
