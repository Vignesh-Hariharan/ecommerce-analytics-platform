# Data quality

Figures below come from a full-data run on 5 December 2026 (dbt-core 1.11.11,
DuckDB). The same build runs in CI on the committed sample in `ci/sample_data`.

## Build and test results

`dbt build` on the full data: 102 of 102 nodes passed (19 models, 1 seed,
82 tests). No warnings, no skips.

| Area | What is tested |
|---|---|
| Keys | Primary keys unique and not null; order line (`order_id`, `order_item_id`) and payment (`order_id`, `payment_sequential`) unique as pairs |
| Relationships | Every order line, payment and review points to an existing order; items to existing products and sellers |
| Values | Order status, payment type, review score 1 to 5, non-negative prices, freight and payments |
| Grain | `fct_orders` and `fct_order_items` have the same row counts as their staging models |
| Reconciliation | Item value, freight and item count in `fct_orders` equal the sum of `fct_order_items` per order, to the cent |
| Delivery | No delivery before purchase; every valid delivery is either on time or late, never both or neither; lifecycle stages add up to total delivery hours |
| Buyers | Exactly one first order per buyer; one row per cohort and month, month 0 equals the cohort size, active buyers never exceed it |

## Loaded vs modelled rows

| Source file | CSV rows | Loaded (raw) | Staging | Mart |
|---|---:|---:|---:|---|
| orders | 99,441 | 99,441 | 99,441 | `fct_orders` 99,441 |
| order_items | 112,650 | 112,650 | 112,650 | `fct_order_items` 112,650 |
| order_payments | 103,886 | 103,886 | 103,886 | rolled up into `fct_orders` |
| order_reviews | 99,224 | 99,224 | 99,224 | one review per order in `fct_orders` |
| customers | 99,441 | 99,441 | 99,441 | `dim_customers` 99,441 |
| products | 32,951 | 32,951 | 32,951 | `dim_products` 32,951 |
| sellers | 3,095 | 3,095 | 3,095 | `dim_sellers` 3,095 |
| category translation | 71 | 71 (dbt seed) | | joined into products |

The geolocation file (1,000,163 rows) is not loaded. The analysis does not use
location beyond the state and city already on customers and sellers.

## Payment reconciliation

Each order's recorded payments are compared with its item value plus freight.
A difference of up to R$0.01 counts as a match.

| Status | Orders | Meaning |
|---|---:|---|
| matched | 98,362 | Payments equal items plus freight within R$0.01 |
| mismatch | 303 | Difference above R$0.01 |
| missing_items | 775 | Payments but no items (603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped) |
| missing_payment | 1 | Items but no payment record |

Across all orders, recorded payments are R$16,008,872.12 and items plus freight
are R$15,843,553.24. The gap of R$165,318.88 breaks down as:

| Part | Amount |
|---|---:|
| Payments on orders with no items | R$162,591.95 |
| Net difference on mismatched orders | R$2,871.06 |
| Net difference on matched orders (one-cent rounding) | -R$0.67 |
| Order with no payment record | -R$143.46 |

Of the 303 mismatches, 264 were paid more than the item total and 39 less. The
median absolute difference is R$5.90 and the largest is R$182.81. The data does
not say why, so these orders are kept and flagged with `payment_match_status`
rather than corrected.
273 matched orders differ by exactly R$0.01.

## Coverage

| Check | Count |
|---|---:|
| Delivered orders | 96,478 |
| With a valid delivery date (used for on-time and late) | 96,470 |
| Excluded: no delivery date recorded | 8 |
| With a complete, ordered lifecycle (used for stage durations) | 95,082 |
| Excluded: carrier handoff before approval | 1,350 |
| Excluded: delivered before carrier handoff | 23 |
| Excluded: no approval time | 14 |
| Excluded: no carrier handoff time | 1 |
| Delivered orders with a review | 95,832 (646 without) |
| Orders with more than one review | 547 |
| Products with no category in the source (shown as `unknown`) | 610 |
| Products whose category has no English translation (Portuguese name kept) | 13, in 2 categories |

Of the 96,470 valid deliveries, 89,936 arrived on or before the estimated date
and 6,534 (6.77%) arrived after it.

## Analysis window

Orders run from 4 September 2016 to 17 October 2018, but the edges are thin:

| Period | Orders | Note |
|---|---:|---|
| 2016 | 329 | 4 in September, 324 in October, none in November, 1 in December |
| January 2017 to July 2018 | 92,580 | Analysis window |
| August 2018 | 6,512 | 279.5 orders a day from 1 to 19 August, 100.1 a day from 20 to 31 August |
| September and October 2018 | 20 | |

Trend, growth and cohort views use January 2017 to July 2018, set once in
`dbt_project.yml` (`analysis_start_month`, `analysis_end_month`). The fact
tables keep every order, so totals and reconciliation cover the full dataset.
