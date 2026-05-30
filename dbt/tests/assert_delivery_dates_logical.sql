-- An order cannot be delivered before it was purchased; any such row points to
-- a source or load problem rather than a real delivery.

select order_id
from {{ ref('fct_orders') }}
where delivered_to_customer_at is not null
  and delivered_to_customer_at < purchased_at
