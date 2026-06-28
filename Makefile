.PHONY: up down test api web

setup:
	./scripts/setup_local.sh

up:
	docker compose up --build

down:
	docker compose down

test:
	env PYTHONPATH=backend .venv/bin/python -m unittest discover backend/tests

api:
	./scripts/dev_backend.sh

web:
	./scripts/dev_frontend.sh
