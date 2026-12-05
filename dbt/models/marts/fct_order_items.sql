-- Order-level fields come from fct_orders so both facts agree. The delivery
-- flags repeat on every item of an order: count distinct orders, not item rows,
-- when measuring the share of late orders.

with items as (
    select * from {{ ref('stg_olist__order_items') }}
),

orders as (
    select * from {{ ref('fct_orders') }}
)

select
    md5(i.order_id || '-' || cast(i.order_item_id as varchar)) as order_item_key,
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    o.customer_id,
    o.customer_unique_id,
    o.order_status,
    o.purchase_date,
    i.item_price,
    i.freight_value,
    i.item_price + i.freight_value as item_total,
    o.valid_delivery,
    o.is_on_time,
    o.is_late
from items i
left join orders o
    on i.order_id = o.order_id
