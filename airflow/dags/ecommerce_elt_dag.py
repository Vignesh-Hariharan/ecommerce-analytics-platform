"""ELT for the Olist e-commerce platform.

Mirrors the command-line pipeline: load raw data, run the dbt models, test them,
and log row counts. The repository is mounted at PROJECT_ROOT inside the
Airflow containers (see airflow/docker-compose.yml), so the full extract in
data/raw is available there. Run `make ingest` once on the host to fetch it.

The Olist extract is a fixed historical dataset, so the DAG has no schedule by
default and is triggered by hand. Set ECOM_DAG_SCHEDULE (a cron expression or
preset such as @daily) to run it on a schedule.
"""

from __future__ import annotations

import os

import pendulum
from airflow.models.dag import DAG
from airflow.operators.bash import BashOperator

PROJECT_ROOT = os.environ.get("PROJECT_ROOT", "/opt/project")
# dbt takes these options after the subcommand: dbt run <options>.
DBT_ARGS = f"--project-dir {PROJECT_ROOT}/dbt --profiles-dir {PROJECT_ROOT}/dbt --target dev"
SCHEDULE = os.environ.get("ECOM_DAG_SCHEDULE") or None

# Tables whose row counts are logged at the end of each run.
COUNT_TABLES = [
    "fct_orders",
    "fct_order_items",
    "dim_customers",
    "dim_products",
    "dim_sellers",
    "dim_date",
    "mart_customer_cohort",
    "mart_delivery_sla",
    "mart_revenue_seller",
]

default_args = {
    "retries": 2,
    "retry_delay": pendulum.duration(minutes=2),
}

with DAG(
    dag_id="ecommerce_elt",
    description="Load Olist data, build dbt models, run tests.",
    schedule=SCHEDULE,
    start_date=pendulum.datetime(2024, 1, 1, tz="UTC"),
    catchup=False,
    # DuckDB allows one writer at a time, so runs must not overlap.
    max_active_runs=1,
    default_args=default_args,
    tags=["dbt", "duckdb", "olist"],
) as dag:

    # Loads the full extract into the same database the dbt dev target uses.
    # It never falls back to the CI sample, which would overwrite the full data.
    ingest_raw = BashOperator(
        task_id="ingest_raw",
        bash_command=(
            f"cd {PROJECT_ROOT} && "
            "if [ ! -d data/raw ]; then "
            "echo 'data/raw not found. Run make ingest on the host first.' >&2; exit 1; "
            "fi && "
            "python ingest/load_raw.py --raw-dir data/raw --skip-download"
        ),
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=f"cd {PROJECT_ROOT} && dbt seed {DBT_ARGS} && dbt run {DBT_ARGS}",
    )

    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=f"cd {PROJECT_ROOT} && dbt test {DBT_ARGS}",
    )

    log_row_counts = BashOperator(
        task_id="log_row_counts",
        bash_command=(
            f"cd {PROJECT_ROOT} && python -c \""
            "import duckdb, os;"
            "con = duckdb.connect(os.environ.get('DBT_DUCKDB_PATH', 'data/olist.duckdb'), read_only=True);"
            f"tables = {COUNT_TABLES!r};"
            "[print(t, con.execute('select count(*) from main.' + t).fetchone()[0]) for t in tables]"
            "\""
        ),
    )

    ingest_raw >> dbt_run >> dbt_test >> log_row_counts
