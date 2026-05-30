with orders as (
    select * from {{ ref('stg_olist__orders') }}
)

select
    order_id,
    customer_id,
    order_status,
    purchased_at,
    delivered_to_customer_at,
    estimated_delivery_at,
    datediff('day', purchased_at, delivered_to_customer_at)   as delivery_days,
    datediff('day', purchased_at, estimated_delivery_at)      as estimated_days,
    datediff('day', estimated_delivery_at, delivered_to_customer_at) as delay_days,
    case
        when delivered_to_customer_at is not null
             and estimated_delivery_at is not null
        then delivered_to_customer_at <= estimated_delivery_at
    end as is_on_time
from orders
