-- The facts keep the grain of their staging sources: one row per order and one
-- row per order line. A join that duplicates or drops rows fails this test.

with counts as (
    select
        'fct_orders' as fact,
        (select count(*) from {{ ref('fct_orders') }})          as fact_rows,
        (select count(*) from {{ ref('stg_olist__orders') }})   as staging_rows
    union all
    select
        'fct_order_items',
        (select count(*) from {{ ref('fct_order_items') }}),
        (select count(*) from {{ ref('stg_olist__order_items') }})
)

select *
from counts
where fact_rows <> staging_rows
