-- Every valid delivery is exactly one of on time or late, and late agrees with
-- the day count. Orders that are not valid deliveries carry no flags.

select
    order_id,
    valid_delivery,
    delay_days,
    is_on_time,
    is_late
from {{ ref('fct_orders') }}
where
    (
        valid_delivery
        and (
            is_on_time is null
            or is_late is null
            or is_on_time = is_late
            or is_late <> (delay_days > 0)
        )
    )
    or (
        not valid_delivery
        and (is_on_time is not null or is_late is not null)
    )
