# E-commerce Analytics Platform

[![dbt CI](https://github.com/Vignesh-Hariharan/ecommerce-analytics-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/Vignesh-Hariharan/ecommerce-analytics-platform/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

An ELT project on the Olist Brazilian e-commerce dataset. Raw CSVs are loaded
into DuckDB, transformed with dbt into a tested star schema, and exported from
the same marts to feed two BI tools: a Tableau delivery-SLA dashboard and a
Power BI revenue dashboard. The DuckDB target keeps the project runnable
locally and in CI; a Snowflake target is configured for the same models.

## Key findings

- Late deliveries draw a 1-star review 53% of the time versus 6.6% when on time
  (about an 8x difference); average review falls from 4.3 to 2.3.
- 8% of delivered orders miss the estimated delivery date, with delivery time
  averaging 12.5 days and varying widely by state.
- Revenue is concentrated: the top 10% of sellers account for 67% of revenue,
  while roughly 3% of customers purchase more than once.

## Architecture

```mermaid
flowchart LR
    A["Olist CSVs (Kaggle)"] --> B[ingest/load_raw.py]
    B --> C[("DuckDB<br/>raw schema")]
    C --> D["dbt<br/>staging -> intermediate -> marts"]
    D --> E[mart_delivery_sla]
    D --> F["dims + fct_order_items<br/>mart_revenue_seller"]
    E --> G["Tableau<br/>Delivery SLA"]
    F --> H["Power BI<br/>Revenue & Seller"]
    I[Airflow DAG] -. "ingest, run, test" .-> D
    J[GitHub Actions] -. "dbt build on PR" .-> D
```

## Data model

```mermaid
erDiagram
    dim_customers ||--o{ fct_orders : customer_id
    dim_customers ||--o{ fct_order_items : customer_id
    dim_sellers   ||--o{ fct_order_items : seller_id
    dim_products  ||--o{ fct_order_items : product_id
    dim_date      ||--o{ fct_orders : purchase_date
    fct_orders    ||--o{ fct_order_items : order_id
```

| Layer | Models |
| --- | --- |
| staging (views) | `stg_olist__orders`, `__order_items`, `__order_payments`, `__order_reviews`, `__customers`, `__sellers`, `__products` |
| intermediate (views) | `int_order_delivery_metrics`, `int_order_financials` |
| marts (tables) | `dim_customers`, `dim_sellers`, `dim_products`, `dim_date`, `fct_orders`, `fct_order_items`, `mart_delivery_sla`, `mart_revenue_seller` |

Tests cover primary-key uniqueness and not-null, referential integrity between
facts and dimensions, accepted values for status and payment type, numeric
ranges (review score 1-5, non-negative prices), and a singular test asserting
deliveries never predate purchase.

## Stack

dbt (DuckDB, Snowflake-configurable) · Python · Apache Airflow · GitHub Actions
· Tableau · Power BI

## Run it

```bash
make setup     # virtualenv + dependencies
make ingest    # download from Kaggle and load DuckDB (needs ~/.kaggle/kaggle.json)
make build     # dbt run + test
make export    # write marts to exports/output for the BI tools
```

CI runs the same `dbt build` against a small committed sample, so it needs no
credentials. To orchestrate the pipeline locally with Airflow: `make airflow-up`
(then visit http://localhost:8080).

## Dashboards

Dashboards: in progress.

## Data source

Olist Brazilian E-Commerce Public Dataset
([Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)). The
full dataset is not stored here; it is downloaded at runtime by
`ingest/load_raw.py`. A small referentially-consistent sample under
`ci/sample_data/` exists only so CI can run the full build without credentials.

## Licensing

This repository mixes two licenses; see [NOTICE](NOTICE) for the full statement.

- **Source code** (Python, SQL, dbt models, config, docs) is licensed under the
  [MIT License](LICENSE).
- **Data** is not. The Olist dataset and the committed `ci/sample_data/` subset
  remain under
  [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/),
  attributed to Olist and redistributed for non-commercial use only
  (see [ci/sample_data/LICENSE](ci/sample_data/LICENSE)).

The MIT badge above reflects the source code; it does not extend to the data.
