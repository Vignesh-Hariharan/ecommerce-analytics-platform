-- Date spine covering the order window so the facts can join to a real
-- calendar instead of deriving date parts at query time.
with spine as (
    select cast(g as date) as date_day
    from generate_series(
        (select cast(min(purchased_at) as date) from {{ ref('stg_olist__orders') }}),
        (select cast(max(purchased_at) as date) from {{ ref('stg_olist__orders') }}),
        interval 1 day
    ) as t(g)
)

select
    date_day,
    extract(year from date_day)    as year,
    extract(quarter from date_day) as quarter,
    extract(month from date_day)   as month,
    strftime(date_day, '%B')       as month_name,
    extract(dow from date_day)     as day_of_week,
    extract(dow from date_day) in (0, 6) as is_weekend
from spine
