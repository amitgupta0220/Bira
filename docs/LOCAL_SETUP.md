# Local Setup

Bira supports two local development paths.

## Docker

Use this when Docker is available:

```bash
cp .env.example .env
make up
```

This starts Postgres, the FastAPI backend, and the Next.js website.

## Virtual Environment

Use this when you want to run services directly on your machine:

```bash
cp .env.example .env
make setup
make api
```

In another terminal:

```bash
make web
```

`make setup` creates `.venv`, installs backend dependencies from PyPI, and installs frontend packages from npm.

## Troubleshooting

If setup fails with messages about DNS, PyPI, npm, or package versions, the machine does not have package registry access. Re-run the setup once internet access is available.

The backend unit tests can still run in the virtual environment because they focus on local parsing, duplicate, and validation logic:

```bash
make test
```

## Expected Local URLs

- Website: `http://localhost:3000`
- API health: `http://localhost:8000/health`
- API docs: `http://localhost:8000/docs`
