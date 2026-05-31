"""Daily ELT for the Olist e-commerce platform.

Mirrors the command-line pipeline: load raw data, run the dbt models, test them,
and log mart row counts. The repository is mounted at PROJECT_ROOT inside the
Airflow containers (see airflow/docker-compose.yml).
"""

from __future__ import annotations

import os

import pendulum
from airflow.models.dag import DAG
from airflow.operators.bash import BashOperator

PROJECT_ROOT = os.environ.get("PROJECT_ROOT", "/opt/project")
DBT = f"dbt --project-dir {PROJECT_ROOT}/dbt --profiles-dir {PROJECT_ROOT}/dbt --target dev"

default_args = {
    "retries": 2,
    "retry_delay": pendulum.duration(minutes=2),
}

with DAG(
    dag_id="ecommerce_elt",
    description="Load Olist data, build dbt models, run tests.",
    schedule="@daily",
    start_date=pendulum.datetime(2024, 1, 1, tz="UTC"),
    catchup=False,
    default_args=default_args,
    tags=["dbt", "duckdb", "olist"],
) as dag:

    # Uses the committed sample so the DAG runs without Kaggle credentials.
    # Point --raw-dir at a full extract (and drop --skip-download) for production.
    ingest_raw = BashOperator(
        task_id="ingest_raw",
        bash_command=(
            f"cd {PROJECT_ROOT} && "
            "python ingest/load_raw.py --raw-dir ci/sample_data --skip-download"
        ),
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=f"cd {PROJECT_ROOT} && {DBT} run",
    )

    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=f"cd {PROJECT_ROOT} && {DBT} test",
    )

    log_row_counts = BashOperator(
        task_id="log_row_counts",
        bash_command=(
            f"cd {PROJECT_ROOT} && python -c \""
            "import duckdb, os;"
            "con = duckdb.connect(os.environ.get('DBT_DUCKDB_PATH', 'data/olist.duckdb'), read_only=True);"
            "tables = ['fct_orders', 'fct_order_items', 'mart_delivery_sla', 'mart_revenue_seller'];"
            "[print(t, con.execute('select count(*) from main.' + t).fetchone()[0]) for t in tables]"
            "\""
        ),
    )

    ingest_raw >> dbt_run >> dbt_test >> log_row_counts
