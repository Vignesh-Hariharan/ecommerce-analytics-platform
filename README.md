# E-commerce Analytics Platform

[![dbt CI](https://github.com/Vignesh-Hariharan/ecommerce-analytics-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/Vignesh-Hariharan/ecommerce-analytics-platform/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

A Power BI report on 96,478 delivered orders from Olist, a Brazilian online
marketplace, and the dbt models behind it. The main question: where do late
orders lose their time, and what does it do to reviews? The
[case study](https://vignesh-hariharan.github.io/projects/commerce/) is a shorter read.

![Customers and fulfillment page of the Power BI report](docs/images/report-customers.png)

## Key findings

Delivered orders, full dataset (September 2016 to October 2018). Amounts are in
Brazilian reais. Definitions are in [docs/modeling_notes.md](docs/modeling_notes.md).

- Late orders get far worse reviews. They receive a 1-star review 53.8% of the
  time, against 6.6% for orders that arrive on time, and their average score is
  2.27 against 4.29.
- Most of the delay is in transit. Late orders take 22.9 days longer, and 87% of
  that is transit (27.9 days against 8.0). Sellers take 5.6 days to hand over a
  late order against 2.7.
- Sellers hand over in about three days whether the buyer is in São Paulo or
  Bahia, but transit averages 5.6 days to São Paulo and 16.1 to Bahia.
- 207 sellers have at least five orders and more than 15% late. They touch 14% of
  late orders, so following up with them alone would not fix most of the problem.
- 6.77% of delivered orders (6,534 of 96,470) arrive after the estimated date,
  compared by calendar date. Eight delivered orders have no delivery date and are
  left out of this rate. Delivery takes 12.5 days on average. Among states
  with at least 500 orders it ranges from 8.7 days in São Paulo to 23.7 in Pará.
- Delivered GMV (item prices, R$13.2M) is concentrated: the top 10% of sellers
  account for 67.1% of it and the top 20 sellers for 21.3%.
- Buyers rarely come back. 2.16% of buyers made a delivered purchase on a later
  day than their first. In the monthly cohorts (January 2017 to July 2018),
  0.48% bought again in the month after their first purchase.
- Black Friday 2017 (24 November) had 1,176 orders, 4.7 times the November
  daily average.

The stage figures show where the time goes, not what caused it.

## Report

| Overview | Sellers |
| --- | --- |
| ![Overview page](docs/images/report-overview.png) | ![Sellers page](docs/images/report-sellers.png) |

Opening a seller from the table compares them with the marketplace. The largest
seller hands orders over faster than average (2.4 days against 2.9) but is late
more often (10.5% against 6.8%), because transit takes 12.3 days against 9.4.

![Seller details page](docs/images/report-seller-details.png)

The report is saved as a Power BI project in [`powerbi/`](powerbi), so the DAX
measures and page layouts are readable as text. To open it, run `make export`,
open `powerbi/Ecommerce.pbip` in Power BI Desktop and set the `CsvFolder`
parameter to the `exports/output` folder. The data is not included.

## Architecture

```mermaid
flowchart LR
    A["Olist CSVs (Kaggle)"] --> B[ingest/load_raw.py]
    B --> C[("DuckDB<br/>raw schema")]
    C --> D["dbt<br/>staging -> intermediate -> marts"]
    D --> F["fct_orders, fct_order_items<br/>dimensions, mart_customer_cohort"]
    F --> E["exports/marts_to_csv.py"]
    E --> H["Power BI report"]
    I["Airflow DAG<br/>(optional)"] -. "ingest, run, test" .-> D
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
    dim_date      ||--o{ fct_order_items : purchase_date
    fct_orders    ||--o{ fct_order_items : order_id
    mart_customer_cohort {
        date cohort_month
        int month_number
        int cohort_size
        int active_buyers
    }
```

| Layer | Models |
| --- | --- |
| staging (views) | `stg_olist__orders`, `__order_items`, `__order_payments`, `__order_reviews`, `__customers`, `__sellers`, `__products` |
| intermediate (views) | `int_order_delivery_metrics`, `int_order_financials`, `int_buyer_order_history` |
| marts (tables) | `dim_customers`, `dim_sellers`, `dim_products`, `dim_date`, `fct_orders`, `fct_order_items`, `mart_customer_cohort`, `mart_delivery_sla`, `mart_revenue_seller` |

`mart_customer_cohort` stands alone: one row per first-purchase month and months
since first purchase, for January 2017 to July 2018.

The full build runs 82 tests. Besides key, relationship and accepted-value
checks, they confirm that the facts keep the row counts of their sources, that
order totals equal the sum of their items to the cent, that every valid delivery
is either on time or late, that lifecycle stages add up to total delivery time,
and that each buyer has exactly one first order. Results from a full-data run,
row counts and the payment reconciliation are in
[docs/data_quality.md](docs/data_quality.md).

## Stack

dbt · DuckDB · Python · Power BI · GitHub Actions · Apache Airflow (optional)

## Run it

```bash
make setup     # virtualenv + dependencies
make ingest    # download from Kaggle and load DuckDB (needs ~/.kaggle/kaggle.json)
make build     # dbt run + test
make export    # write marts to exports/output for the BI tools
```

CI runs the same `dbt build` against a small committed sample, so it needs no
credentials.

Airflow is optional and experimental. `make airflow-up` starts a local Airflow
(http://localhost:8080) with a DAG that loads `data/raw`, runs dbt and its tests,
and logs row counts. The Olist extract does not change, so the DAG has no
schedule and is triggered by hand; set `ECOM_DAG_SCHEDULE` to schedule it.
Run `make ingest` first so `data/raw` exists.

## Data source

Olist Brazilian E-Commerce Public Dataset
([Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)). The
full dataset is not stored here; it is downloaded at runtime by
`ingest/load_raw.py`. A small sample with matching keys under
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
