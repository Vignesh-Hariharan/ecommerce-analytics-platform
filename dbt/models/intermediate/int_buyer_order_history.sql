-- Buyer history is fixed here, over all delivered orders, so a report filter
-- cannot turn a returning buyer into a new one.
--
-- Returning means a purchase on a later calendar day than the buyer's first.
-- Extra orders on the first day are usually one checkout split into several
-- orders (some share the exact purchase second), so they count as New.

with orders as (
    select
        o.order_id,
        c.customer_unique_id,
        o.purchased_at
    from {{ ref('stg_olist__orders') }} o
    inner join {{ ref('stg_olist__customers') }} c
        on o.customer_id = c.customer_id
    where o.order_status = 'delivered'
),

ranked as (
    select
        order_id,
        customer_unique_id,
        purchased_at,
        row_number() over (
            partition by customer_unique_id
            order by purchased_at, order_id
        ) as buyer_order_number,
        min(purchased_at) over (partition by customer_unique_id) as first_purchase_at
    from orders
)

select
    order_id,
    customer_unique_id,
    purchased_at,
    buyer_order_number,
    first_purchase_at,
    cast(date_trunc('month', first_purchase_at) as date) as cohort_month,
    case
        when cast(purchased_at as date) > cast(first_purchase_at as date) then 'Returning'
        else 'New'
    end as buyer_order_type
from ranked
