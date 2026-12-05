-- Approval, pre-carrier and transit hours must add up to total delivery hours.
-- The tolerance only absorbs rounding in the hour conversion.

select
    order_id,
    approval_hours,
    pre_carrier_hours,
    transit_hours,
    total_delivery_hours
from {{ ref('fct_orders') }}
where valid_lifecycle
  and (
      approval_hours is null
      or pre_carrier_hours is null
      or transit_hours is null
      or total_delivery_hours is null
      or abs(total_delivery_hours - approval_hours - pre_carrier_hours - transit_hours) > 0.000001
  )
