"""Load the Olist e-commerce CSVs into a DuckDB `raw` schema.

The canonical source is the Kaggle dataset `olistbr/brazilian-ecommerce`. If the
CSVs are not already present locally, they are fetched with the Kaggle CLI, which
requires credentials in ~/.kaggle/kaggle.json.

For CI (`--target ci`) a deterministic, referentially-consistent subset is loaded
so the full dbt build and tests run quickly without shipping the dataset.
"""

from __future__ import annotations

import argparse
import os
import subprocess
from pathlib import Path

import duckdb

KAGGLE_DATASET = "olistbr/brazilian-ecommerce"

# Must match the default paths in dbt/profiles.yml.
DEFAULT_DB_PATHS = {"dev": "data/olist.duckdb", "ci": "data/olist_ci.duckdb"}

# raw table name -> source CSV file
TABLES: dict[str, str] = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "products": "olist_products_dataset.csv",
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=["dev", "ci"], default="dev")
    parser.add_argument(
        "--duckdb-path",
        default=os.environ.get("DBT_DUCKDB_PATH"),
        help="Defaults to data/olist.duckdb for dev and data/olist_ci.duckdb for ci.",
    )
    parser.add_argument("--raw-dir", default="data/raw")
    parser.add_argument(
        "--sample-orders",
        type=int,
        default=4000,
        help="Number of orders to keep when --target ci.",
    )
    parser.add_argument(
        "--skip-download",
        action="store_true",
        help="Fail instead of downloading if CSVs are missing.",
    )
    return parser.parse_args()


def ensure_raw_csvs(raw_dir: Path, skip_download: bool) -> None:
    missing = [f for f in TABLES.values() if not (raw_dir / f).exists()]
    if not missing:
        return
    if skip_download:
        raise FileNotFoundError(
            f"Missing CSVs in {raw_dir}: {missing}. Remove --skip-download to fetch them."
        )

    raw_dir.mkdir(parents=True, exist_ok=True)
    print(f"Downloading {KAGGLE_DATASET} into {raw_dir} ...")
    try:
        subprocess.run(
            ["kaggle", "datasets", "download", "-d", KAGGLE_DATASET, "-p", str(raw_dir), "--unzip"],
            check=True,
        )
    except FileNotFoundError as exc:
        raise RuntimeError(
            "The `kaggle` CLI is not installed. Install requirements.txt first."
        ) from exc
    except subprocess.CalledProcessError as exc:
        raise RuntimeError(
            "Kaggle download failed. Confirm ~/.kaggle/kaggle.json exists and the "
            "dataset terms are accepted at kaggle.com."
        ) from exc

    still_missing = [f for f in TABLES.values() if not (raw_dir / f).exists()]
    if still_missing:
        raise FileNotFoundError(f"CSVs still missing after download: {still_missing}")


def load_full(con: duckdb.DuckDBPyConnection, raw_dir: Path) -> None:
    con.execute("CREATE SCHEMA IF NOT EXISTS raw;")
    for table, csv_file in TABLES.items():
        path = (raw_dir / csv_file).resolve()
        con.execute(
            f"CREATE OR REPLACE TABLE raw.{table} AS "
            f"SELECT * FROM read_csv_auto(?, header = true, sample_size = -1);",
            [str(path)],
        )


def downsample(con: duckdb.DuckDBPyConnection, n_orders: int) -> None:
    """Keep a deterministic subset of orders and every row that references them."""
    con.execute(
        "CREATE OR REPLACE TEMP TABLE sample_order_ids AS "
        "SELECT order_id FROM raw.orders ORDER BY order_id LIMIT ?;",
        [n_orders],
    )

    filters = {
        "orders": "order_id IN (SELECT order_id FROM sample_order_ids)",
        "order_items": "order_id IN (SELECT order_id FROM sample_order_ids)",
        "order_payments": "order_id IN (SELECT order_id FROM sample_order_ids)",
        "order_reviews": "order_id IN (SELECT order_id FROM sample_order_ids)",
        "customers": "customer_id IN (SELECT customer_id FROM raw.orders)",
        "products": "product_id IN (SELECT product_id FROM raw.order_items)",
        "sellers": "seller_id IN (SELECT seller_id FROM raw.order_items)",
    }

    # Orders and their direct children must be narrowed before the dimensions,
    # because the dimension filters read from the already-narrowed fact tables.
    order = ["orders", "order_items", "order_payments", "order_reviews", "customers", "products", "sellers"]
    for table in order:
        con.execute(f"CREATE OR REPLACE TEMP TABLE _tmp AS SELECT * FROM raw.{table} WHERE {filters[table]};")
        con.execute(f"CREATE OR REPLACE TABLE raw.{table} AS SELECT * FROM _tmp;")
    con.execute("DROP TABLE IF EXISTS _tmp;")


def summarize(con: duckdb.DuckDBPyConnection) -> None:
    print("\nLoaded raw tables:")
    for table in TABLES:
        (count,) = con.execute(f"SELECT count(*) FROM raw.{table};").fetchone()
        if count == 0:
            raise ValueError(f"raw.{table} loaded 0 rows; check the source CSV.")
        print(f"  raw.{table:<16} {count:>8,} rows")


def main() -> None:
    args = parse_args()
    raw_dir = Path(args.raw_dir)
    db_path = Path(args.duckdb_path or DEFAULT_DB_PATHS[args.target])
    db_path.parent.mkdir(parents=True, exist_ok=True)

    ensure_raw_csvs(raw_dir, args.skip_download)

    con = duckdb.connect(str(db_path))
    try:
        load_full(con, raw_dir)
        if args.target == "ci":
            print(f"Downsampling to {args.sample_orders} orders for CI ...")
            downsample(con, args.sample_orders)
        summarize(con)
    finally:
        con.close()

    print(f"\nDone. DuckDB database at {db_path.resolve()}")


if __name__ == "__main__":
    main()
