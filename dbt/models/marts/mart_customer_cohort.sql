-- Monthly buyer cohorts: one row per first-purchase month and months since
-- first purchase, for delivered orders inside the analysis window. Months a
-- cohort has not reached by the end of the window are left out, not zero-filled.

{% set start_month = "date '" ~ var('analysis_start_month') ~ "'" %}
{% set end_month = "date '" ~ var('analysis_end_month') ~ "'" %}

with activity as (
    select distinct
        customer_unique_id,
        cohort_month,
        cast(date_trunc('month', purchase_date) as date) as activity_month
    from {{ ref('fct_orders') }}
    where order_status = 'delivered'
      and cohort_month >= {{ start_month }}
      and cohort_month <= {{ end_month }}
      and cast(date_trunc('month', purchase_date) as date) <= {{ end_month }}
),

cohort_sizes as (
    select
        cohort_month,
        count(distinct customer_unique_id) as cohort_size
    from activity
    group by cohort_month
),

monthly_activity as (
    select
        cohort_month,
        datediff('month', cohort_month, activity_month) as month_number,
        count(distinct customer_unique_id)              as active_buyers
    from activity
    group by 1, 2
),

cohort_grid as (
    select
        c.cohort_month,
        c.cohort_size,
        cast(r.month_number as integer) as month_number
    from cohort_sizes c
    cross join range(0, datediff('month', {{ start_month }}, {{ end_month }}) + 1) as r(month_number)
    where r.month_number <= datediff('month', c.cohort_month, {{ end_month }})
)

select
    g.cohort_month,
    g.month_number,
    g.cohort_size,
    coalesce(a.active_buyers, 0) as active_buyers
from cohort_grid g
left join monthly_activity a
    on g.cohort_month = a.cohort_month
   and g.month_number = a.month_number
