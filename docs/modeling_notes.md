# Modeling notes

Decisions that change a number in the report, and why each was made. Counts are
from the full data unless stated.

| Decision | Why | Effect |
|---|---|---|
| A buyer is `customer_unique_id`, not `customer_id` | Olist issues a new `customer_id` for every order, so counting it makes every buyer look new | 96,096 buyers across all orders; 93,358 with a delivered order |
| Sales measures use delivered orders only | Canceled, unavailable and in-flight orders never completed | Delivered GMV R$13,221,498.11; non-delivered order value R$423,779.49 is left out |
| Sales are named by what they measure (Delivered GMV, Delivered Freight, Gross Delivered Order Value, Recorded Payments), never "revenue" | The data has item prices and payments, not Olist's commission income | Avoids presenting buyer spend as platform revenue |
| Money is `decimal(18,2)`, not floating point | Floating-point sums drift by fractions of a cent and turn into false mismatches | 303 payment mismatches instead of 380 under floating point; order and item totals reconcile exactly |
| Payments match items plus freight within R$0.01 | 273 orders differ by exactly one cent, which reads as rounding; the tolerance is a project assumption, not a published rule | 303 orders outside the tolerance |
| On time and late compare calendar dates | The estimated delivery date is stored as midnight, so a timestamp comparison marks an order delivered on its estimated day as late | Late share 6.77% (6,534 orders) by date; it would be 8.11% (7,826) by timestamp |
| A delivery counts only with a delivery date on or after purchase and an estimate on or after purchase | Missing or reversed dates cannot be scored as on time or late | 96,470 of 96,478 delivered orders |
| Lifecycle stages (approval, seller to carrier, transit) use only orders whose timestamps are in order | 1,350 orders record the carrier handoff before payment approval, and 23 record delivery before handoff | 95,082 orders in stage comparisons; stages are compared for late vs on-time orders, not treated as proof of who caused a delay |
| A "Returning" order is a purchase on a later day than the buyer's first | 786 buyers have more than one delivered order but all on the same day; counting those as repeat buying overstates loyalty | 2,015 repeat buyers (2.16% of buyers with a delivered order); counting any second order would give 2,801 (3.0%) |
| One review per order: latest created, then latest answered, then highest `review_id` | 547 orders have more than one review, and the extra keys make the choice repeatable | 95,832 delivered orders with a review |
| Untranslated categories keep the Portuguese name; missing ones become `unknown` | Dropping them would remove products from category totals | 13 products in 2 untranslated categories; 610 products `unknown` |
| Analysis window January 2017 to July 2018 | 2016 has 329 orders and no November; daily orders fall from 279.5 to 100.1 after 19 August 2018 | Trends and cohorts use 19 complete months; facts keep all 99,441 orders |
| Cohorts are monthly by first delivered purchase, without zero-filled months a cohort has not reached | A cohort that started in June 2018 has only two observed months by July 2018 | 19 cohorts, 86,950 buyers; 0.48% of buyers bought again the month after their first |
| Date table spans full calendar years (2016 to 2018) | Power BI time intelligence expects a date table that covers whole years | 1,096 days; the report window is applied as a filter, not by trimming the table |
