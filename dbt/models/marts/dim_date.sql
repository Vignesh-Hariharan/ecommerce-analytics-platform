-- Calendar from 1 January of the first purchase year to 31 December of the last,
-- so the date table spans full years as Power BI time intelligence expects.
-- The report window is applied in the report, not by trimming this table.
with bounds as (
    select
        cast(date_trunc('year', min(purchased_at)) as date) as first_day,
        cast(date_trunc('year', max(purchased_at)) + interval 1 year - interval 1 day as date) as last_day
    from {{ ref('stg_olist__orders') }}
),

spine as (
    select cast(g as date) as date_day
    from bounds, generate_series(first_day, last_day, interval 1 day) as t(g)
)

select
    date_day,
    extract(year from date_day)    as year,
    extract(quarter from date_day) as quarter,
    extract(month from date_day)   as month,
    strftime(date_day, '%B')       as month_name,
    cast(date_trunc('month', date_day) as date) as month_start,
    strftime(date_day, '%Y-%m')    as year_month,
    extract(year from date_day) * 100 + extract(month from date_day) as year_month_sort,
    extract(dow from date_day)     as day_of_week,
    extract(dow from date_day) in (0, 6) as is_weekend
from spine
