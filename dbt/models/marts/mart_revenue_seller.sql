-- Seller summary of delivered sales. Amounts are what buyers paid for goods and
-- shipping, not Olist's income. Sellers with no delivered sales stay in with zeros.

with delivered_items as (
    select *
    from {{ ref('fct_order_items') }}
    where order_status = 'delivered'
),

sellers as (
    select * from {{ ref('dim_sellers') }}
),

seller_totals as (
    select
        seller_id,
        count(distinct order_id) as delivered_orders,
        count(*)                 as delivered_items,
        sum(item_price)          as delivered_gmv,
        sum(freight_value)       as delivered_freight,
        sum(item_total)          as gross_delivered_order_value
    from delivered_items
    group by seller_id
)

select
    s.seller_id,
    s.state                                       as seller_state,
    s.city                                        as seller_city,
    coalesce(t.delivered_orders, 0)               as delivered_orders,
    coalesce(t.delivered_items, 0)                as delivered_items,
    coalesce(t.delivered_gmv, 0)                  as delivered_gmv,
    coalesce(t.delivered_freight, 0)              as delivered_freight,
    coalesce(t.gross_delivered_order_value, 0)    as gross_delivered_order_value,
    t.delivered_gmv / nullif(t.delivered_items, 0) as avg_item_price
from sellers s
left join seller_totals t
    on s.seller_id = t.seller_id
