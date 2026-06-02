.PHONY: setup ingest build test docs export clean airflow-up airflow-down

DBT_FLAGS := --project-dir dbt --profiles-dir dbt

setup:
	python3 -m venv .venv
	. .venv/bin/activate && pip install --upgrade pip && pip install -r requirements.txt

ingest:
	. .venv/bin/activate && python ingest/load_raw.py

build:
	. .venv/bin/activate && dbt build $(DBT_FLAGS)

test:
	. .venv/bin/activate && dbt test $(DBT_FLAGS)

docs:
	. .venv/bin/activate && dbt docs generate $(DBT_FLAGS)

export:
	. .venv/bin/activate && python exports/marts_to_csv.py

clean:
	. .venv/bin/activate && dbt clean $(DBT_FLAGS)
	rm -f data/olist.duckdb

airflow-up:
	cd airflow && docker compose up -d

airflow-down:
	cd airflow && docker compose down
