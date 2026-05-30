with items as (
    select * from {{ ref('stg_olist__order_items') }}
),

payments as (
    select * from {{ ref('stg_olist__order_payments') }}
),

item_rollup as (
    select
        order_id,
        count(*)           as item_count,
        sum(item_price)    as items_value,
        sum(freight_value) as freight_value
    from items
    group by order_id
),

payment_rollup as (
    select
        order_id,
        sum(payment_value)        as payment_value,
        max(payment_installments) as max_installments
    from payments
    group by order_id
)

select
    coalesce(i.order_id, p.order_id)             as order_id,
    coalesce(i.item_count, 0)                    as item_count,
    coalesce(i.items_value, 0)                   as items_value,
    coalesce(i.freight_value, 0)                 as freight_value,
    coalesce(i.items_value, 0) + coalesce(i.freight_value, 0) as order_value,
    p.payment_value,
    p.max_installments
from item_rollup i
full outer join payment_rollup p
    on i.order_id = p.order_id
