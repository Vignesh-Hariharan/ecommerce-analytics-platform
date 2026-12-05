-- One row per cohort and month; month 0 equals the cohort size; active buyers
-- never exceed the cohort or go negative.

select cohort_month, month_number, 'duplicate row' as problem
from {{ ref('mart_customer_cohort') }}
group by cohort_month, month_number
having count(*) > 1

union all

select cohort_month, month_number, 'active buyers out of range'
from {{ ref('mart_customer_cohort') }}
where active_buyers > cohort_size
   or active_buyers < 0
   or (month_number = 0 and active_buyers <> cohort_size)
