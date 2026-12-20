"""Export marts from DuckDB to CSV for Power BI.

The Power BI model loads the two facts, the four dimensions and the cohort mart.
The seller and delivery summaries are exported as standalone tables and are not
part of that model. 
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path

import duckdb

EXPORTS = {
    # Power BI model
    "fct_orders": "fct_orders.csv",
    "fct_order_items": "fct_order_items.csv",
    "dim_customers": "dim_customers.csv",
    "dim_products": "dim_products.csv",
    "dim_sellers": "dim_sellers.csv",
    "dim_date": "dim_date.csv",
    "mart_customer_cohort": "mart_customer_cohort.csv",
    # Standalone summaries
    "mart_revenue_seller": "mart_revenue_seller.csv",
    "mart_delivery_sla": "mart_delivery_sla.csv",
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--duckdb-path",
        default=os.environ.get("DBT_DUCKDB_PATH", "data/olist.duckdb"),
    )
    parser.add_argument("--out-dir", default="exports/output")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    db_path = Path(args.duckdb_path)
    if not db_path.exists():
        raise FileNotFoundError(
            f"{db_path} not found. Run `make ingest && make build` first."
        )

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    con = duckdb.connect(str(db_path), read_only=True)
    try:
        for table, filename in EXPORTS.items():
            target = (out_dir / filename).resolve()
            con.execute(
                f"COPY (SELECT * FROM main.{table}) TO '{target}' (HEADER, DELIMITER ',');"
            )
            (rows,) = con.execute(f"SELECT count(*) FROM main.{table};").fetchone()
            print(f"  {filename:<28} {rows:>8,} rows")
    finally:
        con.close()

    print(f"\nExports written to {out_dir.resolve()}")


if __name__ == "__main__":
    main()
