.PHONY: setup ingest build test docs export clean airflow-up airflow-down publish

DBT := dbt --project-dir dbt --profiles-dir dbt

setup:
	python3 -m venv .venv
	. .venv/bin/activate && pip install --upgrade pip && pip install -r requirements.txt

ingest:
	. .venv/bin/activate && python ingest/load_raw.py

build:
	. .venv/bin/activate && $(DBT) build

test:
	. .venv/bin/activate && $(DBT) test

docs:
	. .venv/bin/activate && $(DBT) docs generate

export:
	. .venv/bin/activate && python exports/marts_to_csv.py

clean:
	. .venv/bin/activate && $(DBT) clean
	rm -f data/olist.duckdb

airflow-up:
	cd airflow && docker compose up -d

airflow-down:
	cd airflow && docker compose down
