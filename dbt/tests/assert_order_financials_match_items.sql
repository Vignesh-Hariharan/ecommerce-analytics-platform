-- Order-level item value, freight and item count in fct_orders must equal the
-- sum of that order's rows in fct_order_items, to the cent. Order pages and
-- seller or category pages then report the same totals.

with item_totals as (
    select
        order_id,
        count(*)           as item_count,
        sum(item_price)    as items_value,
        sum(freight_value) as freight_value,
        sum(item_total)    as order_value
    from {{ ref('fct_order_items') }}
    group by order_id
),

orders as (
    select
        order_id,
        coalesce(item_count, 0)    as item_count,
        coalesce(items_value, 0)   as items_value,
        coalesce(freight_value, 0) as freight_value,
        coalesce(order_value, 0)   as order_value
    from {{ ref('fct_orders') }}
)

select
    coalesce(o.order_id, i.order_id) as order_id,
    o.item_count    as order_item_count,
    i.item_count    as fact_item_count,
    o.items_value   as order_items_value,
    i.items_value   as fact_items_value,
    o.freight_value as order_freight_value,
    i.freight_value as fact_freight_value
from orders o
full outer join item_totals i
    on o.order_id = i.order_id
where o.order_id is null
   or o.item_count    <> coalesce(i.item_count, 0)
   or o.items_value   <> coalesce(i.items_value, 0)
   or o.freight_value <> coalesce(i.freight_value, 0)
   or o.order_value   <> coalesce(i.order_value, 0)
