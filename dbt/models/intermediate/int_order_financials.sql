-- Items and payments are rolled up to one row per order before joining, so an
-- order with several items and several payments is not multiplied.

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
        count(*)                  as payment_count,
        sum(payment_value)        as payment_value,
        max(payment_installments) as max_installments
    from payments
    group by order_id
),

combined as (
    select
        coalesce(i.order_id, p.order_id)                          as order_id,
        coalesce(i.item_count, 0)                                 as item_count,
        coalesce(i.items_value, 0)                                as items_value,
        coalesce(i.freight_value, 0)                              as freight_value,
        coalesce(i.items_value, 0) + coalesce(i.freight_value, 0) as order_value,
        coalesce(p.payment_count, 0)                              as payment_count,
        p.payment_value,
        p.max_installments
    from item_rollup i
    full outer join payment_rollup p
        on i.order_id = p.order_id
)

select
    *,
    case
        when payment_value is not null and item_count > 0
        then payment_value - order_value
    end as payment_difference,
    -- One-cent tolerance absorbs rounding between the payment and item totals.
    case
        when payment_value is null then 'missing_payment'
        when item_count = 0 then 'missing_items'
        when abs(payment_value - order_value) <= 0.01 then 'matched'
        else 'mismatch'
    end as payment_match_status
from combined
