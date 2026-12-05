with items as (
    select * from {{ ref('stg_olist__order_items') }}
),

orders as (
    select * from {{ ref('stg_olist__orders') }}
),

customers as (
    select * from {{ ref('stg_olist__customers') }}
)

select
    md5(i.order_id || '-' || cast(i.order_item_id as varchar)) as order_item_key,
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    o.customer_id,
    c.customer_unique_id,
    o.order_status,
    cast(o.purchased_at as date) as purchase_date,
    i.item_price,
    i.freight_value,
    i.item_price + i.freight_value as item_total
from items i
left join orders o
    on i.order_id = o.order_id
left join customers c
    on o.customer_id = c.customer_id
