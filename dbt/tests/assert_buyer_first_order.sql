-- Every buyer with a delivered order has exactly one order numbered 1, and
-- that order is New.

select customer_unique_id
from {{ ref('int_buyer_order_history') }}
group by customer_unique_id
having count(*) filter (where buyer_order_number = 1) <> 1
    or count(*) filter (where buyer_order_number = 1 and buyer_order_type <> 'New') > 0
