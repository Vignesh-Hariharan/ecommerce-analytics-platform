with orders as (
    select * from {{ ref('fct_orders') }}
),

customers as (
    select * from {{ ref('dim_customers') }}
)

select
    o.order_id,
    o.purchase_date,
    c.state                              as customer_state,
    c.city                               as customer_city,
    o.delivery_days,
    o.estimated_days,
    o.delay_days,
    o.is_on_time,
    o.delay_days > 0                     as is_late,
    o.freight_value,
    o.order_value,
    o.review_score
from orders o
left join customers c
    on o.customer_id = c.customer_id
where o.order_status = 'delivered'
  and o.delivered_to_customer_at is not null
