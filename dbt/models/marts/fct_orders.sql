with orders as (
    select * from {{ ref('stg_olist__orders') }}
),

delivery as (
    select * from {{ ref('int_order_delivery_metrics') }}
),

financials as (
    select * from {{ ref('int_order_financials') }}
),

customers as (
    select * from {{ ref('stg_olist__customers') }}
),

history as (
    select * from {{ ref('int_buyer_order_history') }}
),

-- Keep the most recent review per order. The creation date has no time of day,
-- so same-day reviews are ordered by when they were answered.
reviews_ranked as (
    select
        order_id,
        review_score,
        row_number() over (
            partition by order_id
            order by
                review_created_at desc nulls last,
                review_answered_at desc nulls last,
                review_id desc
        ) as review_rank
    from {{ ref('stg_olist__order_reviews') }}
),

latest_review as (
    select order_id, review_score
    from reviews_ranked
    where review_rank = 1
)

select
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    o.order_status,
    o.purchased_at,
    cast(o.purchased_at as date) as purchase_date,
    o.approved_at,
    o.delivered_to_carrier_at,
    o.delivered_to_customer_at,
    o.estimated_delivery_at,
    d.valid_delivery,
    d.valid_lifecycle,
    d.delivery_days,
    d.estimated_days,
    d.delay_days,
    d.days_late,
    d.is_on_time,
    d.is_late,
    d.approval_hours,
    d.pre_carrier_hours,
    d.transit_hours,
    d.total_delivery_hours,
    f.item_count,
    f.items_value,
    f.freight_value,
    f.order_value,
    f.payment_count,
    f.payment_value,
    f.payment_difference,
    f.payment_match_status,
    f.max_installments,
    h.buyer_order_number,
    h.buyer_order_type,
    h.first_purchase_at,
    h.cohort_month,
    r.review_score
from orders o
left join customers c     on o.customer_id = c.customer_id
left join delivery d      on o.order_id = d.order_id
left join financials f    on o.order_id = f.order_id
left join history h       on o.order_id = h.order_id
left join latest_review r on o.order_id = r.order_id
