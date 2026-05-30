with order_items as (
    select * from {{ ref('fct_order_items') }}
),

sellers as (
    select * from {{ ref('dim_sellers') }}
)

select
    s.seller_id,
    s.state                       as seller_state,
    s.city                        as seller_city,
    count(distinct i.order_id)    as order_count,
    count(*)                      as item_count,
    sum(i.item_price)             as items_revenue,
    sum(i.freight_value)          as freight_revenue,
    sum(i.item_total)             as total_revenue,
    avg(i.item_price)             as avg_item_price
from order_items i
left join sellers s
    on i.seller_id = s.seller_id
group by s.seller_id, s.state, s.city
