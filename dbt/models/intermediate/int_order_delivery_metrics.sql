-- The estimated delivery date is stored as midnight, so on-time and late are
-- judged on calendar dates. Comparing full timestamps marks an order delivered
-- on its estimated day as not on time.

with orders as (
    select * from {{ ref('stg_olist__orders') }}
),

eligibility as (
    select
        *,
        coalesce(
            order_status = 'delivered'
            and delivered_to_customer_at >= purchased_at
            and cast(estimated_delivery_at as date) >= cast(purchased_at as date),
            false
        ) as valid_delivery,
        coalesce(
            order_status = 'delivered'
            and approved_at >= purchased_at
            and delivered_to_carrier_at >= approved_at
            and delivered_to_customer_at >= delivered_to_carrier_at,
            false
        ) as valid_lifecycle
    from orders
)

select
    order_id,
    customer_id,
    order_status,
    purchased_at,
    approved_at,
    delivered_to_carrier_at,
    delivered_to_customer_at,
    estimated_delivery_at,
    valid_delivery,
    valid_lifecycle,

    case
        when valid_delivery
        then datediff('day', cast(purchased_at as date), cast(delivered_to_customer_at as date))
    end as delivery_days,

    case
        when cast(estimated_delivery_at as date) >= cast(purchased_at as date)
        then datediff('day', cast(purchased_at as date), cast(estimated_delivery_at as date))
    end as estimated_days,

    case
        when valid_delivery
        then datediff('day', cast(estimated_delivery_at as date), cast(delivered_to_customer_at as date))
    end as delay_days,

    case
        when valid_delivery
        then cast(delivered_to_customer_at as date) <= cast(estimated_delivery_at as date)
    end as is_on_time,

    case
        when valid_delivery
        then cast(delivered_to_customer_at as date) > cast(estimated_delivery_at as date)
    end as is_late,

    case
        when valid_delivery
        then greatest(
            datediff('day', cast(estimated_delivery_at as date), cast(delivered_to_customer_at as date)),
            0
        )
    end as days_late,

    case
        when valid_lifecycle
        then datediff('second', purchased_at, approved_at) / 3600.0
    end as approval_hours,

    case
        when valid_lifecycle
        then datediff('second', approved_at, delivered_to_carrier_at) / 3600.0
    end as pre_carrier_hours,

    case
        when valid_lifecycle
        then datediff('second', delivered_to_carrier_at, delivered_to_customer_at) / 3600.0
    end as transit_hours,

    case
        when valid_lifecycle
        then datediff('second', purchased_at, delivered_to_customer_at) / 3600.0
    end as total_delivery_hours

from eligibility
